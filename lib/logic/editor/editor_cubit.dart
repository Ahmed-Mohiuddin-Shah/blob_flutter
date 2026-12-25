import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/composition/composition_repo.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/services/draft_store.dart';
import 'package:blob_flutter/services/media_prepare.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart' show XFile;

enum EditorMode { create, compose, remix }

enum EditorStep {
  loading,

  /// The design could not be loaded. The editor must not open: saving an empty
  /// one would replace the sticker.
  failed,
  pick,
  edit,
  finish,
  done,
}

enum PickProblem { gifTooBig, videoTooBig, imageTooBig, unsupported }

class EditorState extends Equatable {
  const EditorState({
    this.step = EditorStep.loading,
    this.sticker,
    this.stored,
    this.source,
    this.design,
    this.draft,
    this.initialForm = const StickerDetailsForm(),
    this.preparing = false,
    this.problem,
    this.sending = false,
    this.sent = 0,
    this.error,
    this.resultSlug,
  });

  final EditorStep step;

  /// The sticker being changed or remixed.
  final StickerModel? sticker;
  final StoredDesign? stored;

  /// Picked media, ready for the editor.
  final XFile? source;
  final Design? design;

  /// An unsent sticker from an earlier visit.
  final Draft? draft;
  final StickerDetailsForm initialForm;
  final bool preparing;
  final PickProblem? problem;
  final bool sending;

  /// Files uploaded so far.
  final int sent;
  final ApiError? error;
  final String? resultSlug;

  /// [problem] and [error] go away unless passed again.
  EditorState copyWith({
    EditorStep? step,
    StickerModel? sticker,
    StoredDesign? stored,
    XFile? Function()? source,
    Design? Function()? design,
    Draft? Function()? draft,
    StickerDetailsForm? initialForm,
    bool? preparing,
    PickProblem? problem,
    bool? sending,
    int? sent,
    ApiError? error,
    String? resultSlug,
  }) => EditorState(
    step: step ?? this.step,
    sticker: sticker ?? this.sticker,
    stored: stored ?? this.stored,
    source: source == null ? this.source : source(),
    design: design == null ? this.design : design(),
    draft: draft == null ? this.draft : draft(),
    initialForm: initialForm ?? this.initialForm,
    preparing: preparing ?? this.preparing,
    problem: problem,
    sending: sending ?? this.sending,
    sent: sent ?? this.sent,
    error: error,
    resultSlug: resultSlug ?? this.resultSlug,
  );

  @override
  List<Object?> get props => [
    step,
    sticker,
    stored,
    source,
    design,
    draft,
    initialForm,
    preparing,
    problem,
    sending,
    sent,
    error,
    resultSlug,
  ];
}

/// Pick → edit → details → send, for new stickers, remixes and new versions.
class EditorCubit extends Cubit<EditorState> with XSafeEmitMixin {
  EditorCubit({
    required this.mode,
    required this.owner,
    this.idOrSlug,
    DraftStore? drafts,
  }) : _drafts = drafts ?? DraftStore(),
       super(const EditorState());

  final EditorMode mode;

  /// User id. Drafts of another account stay hidden.
  final String owner;
  final String? idOrSlug;
  final DraftStore _drafts;

  /// Document id → server id. A retry skips what already arrived.
  Map<String, String> _uploaded = {};
  RemixOf? _remixOf;

  Future<void> start() async {
    if (mode == EditorMode.create) {
      final draft = await _drafts.load(owner);
      return xSafeEmit(EditorState(step: EditorStep.pick, draft: draft));
    }
    xSafeEmit(const EditorState());
    final sticker = await StickersRepo.get(idOrSlug!);
    final s = sticker.data;
    if (s == null) return _fail(sticker.error);
    final stored = mode == EditorMode.compose
        ? await CompositionRepo.get(s.id)
        : await CompositionRepo.remixSource(s.id);
    final design = stored.data;
    if (design == null) return _fail(stored.error, s);
    if (mode == EditorMode.remix) {
      _remixOf = (stickerId: s.id, compositionId: design.compositionId);
    }
    xSafeEmit(EditorState(step: EditorStep.edit, sticker: s, stored: design));
  }

  void _fail(ApiError? error, [StickerModel? sticker]) => xSafeEmit(
    EditorState(
      step: EditorStep.failed,
      sticker: sticker,
      error: error ?? const ApiError(),
    ),
  );

  Future<void> pick(XFile file) async {
    xSafeEmit(state.copyWith(preparing: true));
    try {
      final ready = await MediaPrepare.prepare(file);
      xSafeEmit(
        state.copyWith(
          step: EditorStep.edit,
          source: () => ready,
          preparing: false,
        ),
      );
    } catch (e) {
      if (e is! MediaTooBig && e is! MediaUnsupported) {
        appLog.warning('Could not prepare media: $e');
      }
      xSafeEmit(
        state.copyWith(
          preparing: false,
          problem: switch (e) {
            MediaTooBig(type: MediaType.gif) => PickProblem.gifTooBig,
            MediaTooBig(type: MediaType.video) => PickProblem.videoTooBig,
            MediaTooBig() => PickProblem.imageTooBig,
            _ => PickProblem.unsupported,
          },
        ),
      );
    }
  }

  void backToPick() => xSafeEmit(
    state.copyWith(
      step: EditorStep.pick,
      source: () => null,
      design: () => null,
    ),
  );

  void backToEditor() => xSafeEmit(state.copyWith(step: EditorStep.edit));

  /// Whether an editor is waiting behind the last step.
  bool get canGoBackToEditor => state.source != null || state.stored != null;

  Future<void> finish(Design design, StickerDetailsForm form) async {
    _uploaded = {};
    xSafeEmit(state.copyWith(step: EditorStep.finish, design: () => design));
    // Only new stickers: an edit continues from what the server has.
    if (mode == EditorMode.compose) return;
    try {
      await _drafts.save(
        Draft(design: design, form: form, remixOf: _remixOf),
        owner,
      );
    } catch (e) {
      appLog.warning('Could not keep a draft: $e');
    }
  }

  void resumeDraft() {
    final draft = state.draft;
    if (draft == null) return;
    _uploaded = {...draft.uploaded};
    _remixOf = draft.remixOf;
    xSafeEmit(
      state.copyWith(
        step: EditorStep.finish,
        design: () => draft.design,
        initialForm: draft.form,
      ),
    );
  }

  Future<void> discardDraft() async {
    await _drafts.clear();
    xSafeEmit(state.copyWith(draft: () => null));
  }

  Future<void> send(StickerDetailsForm form) async {
    final design = state.design;
    if (design == null || state.sending) return;
    xSafeEmit(state.copyWith(sending: true, sent: 0));
    for (final (i, f) in design.files.where((f) => !f.isStored).indexed) {
      if (!_uploaded.containsKey(f.id)) {
        final r = await CompositionRepo.uploadAsset(f);
        if (r.data == null) return _sendFailed(r.error, form);
        _uploaded[f.id] = r.data!;
      }
      xSafeEmit(state.copyWith(sent: i + 1));
    }
    final ready = Design(
      document: remapAssets(design.document, _uploaded),
      files: design.files,
      chat: design.chat,
      thumbnail: design.thumbnail,
      full: design.full,
      mask: design.mask,
    );
    final String? slug;
    final ApiError? error;
    if (mode == EditorMode.compose) {
      final r = await CompositionRepo.save(state.sticker!.id, ready);
      slug = state.sticker!.slug ?? state.sticker!.id;
      error = r.error;
    } else {
      final r = await CompositionRepo.create(ready, form, remixOf: _remixOf);
      slug = r.data;
      error = r.error;
    }
    if (error != null) return _sendFailed(error, form);
    if (mode != EditorMode.compose) await _drafts.clear();
    xSafeEmit(
      state.copyWith(step: EditorStep.done, sending: false, resultSlug: slug),
    );
  }

  Future<void> _sendFailed(ApiError? error, StickerDetailsForm form) async {
    xSafeEmit(state.copyWith(sending: false, error: error ?? const ApiError()));
    if (mode == EditorMode.compose) return;
    try {
      await _drafts.update(
        Draft(
          design: state.design!,
          form: form,
          uploaded: _uploaded,
          remixOf: _remixOf,
        ),
        owner,
      );
    } catch (e) {
      appLog.warning('Could not update the draft: $e');
    }
  }
}
