import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/logic/editor/editor_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/logic/stickers/sticker_form_cubit.dart';
import 'package:blob_flutter/presentation/editor/editor_surface.dart';
import 'package:blob_flutter/presentation/stickers/sticker_details_fields.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

String _title(BuildContext context, EditorMode mode) => switch (mode) {
  EditorMode.create => context.l10n.uploadSticker,
  EditorMode.compose => context.l10n.editPicture,
  EditorMode.remix => context.l10n.remix,
};

/// Make a sticker, change one, or remix one.
class EditorView extends StatelessWidget {
  const EditorView({super.key, required this.mode, this.idOrSlug});

  final EditorMode mode;
  final String? idOrSlug;

  @override
  Widget build(BuildContext context) => AuthGate(
    title: _title(context, mode),
    needsUpload: true,
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            context.read<LibraryCubit>().loadCategories();
            return EditorCubit(
              mode: mode,
              idOrSlug: idOrSlug,
              owner: context.read<MeCubit>().state.me!.id,
            )..start();
          },
        ),
        BlocProvider(create: (_) => StickerFormCubit()),
      ],
      child: _Steps(mode: mode),
    ),
  );
}

class _Steps extends StatefulWidget {
  const _Steps({required this.mode});

  final EditorMode mode;

  @override
  State<_Steps> createState() => _StepsState();
}

class _StepsState extends State<_Steps> {
  /// The editor has changes nobody saved.
  final _dirty = ValueNotifier(false);

  @override
  void dispose() {
    _dirty.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final cubit = context.read<EditorCubit>();
    final state = cubit.state;
    if (state.sending) return;
    if (state.step == EditorStep.finish && cubit.canGoBackToEditor) {
      return cubit.backToEditor();
    }
    // A finished new sticker is kept as a draft, so nothing is lost there.
    if (state.step == EditorStep.edit &&
        (_dirty.value || state.source != null || state.design != null)) {
      final sure = await confirmAction(
        context,
        title: context.l10n.discardTitle,
        body: context.l10n.discardEditBody,
        action: context.l10n.discard,
      );
      if (!sure || !mounted) return;
    }
    if (state.step == EditorStep.edit && widget.mode == EditorMode.create) {
      _dirty.value = false;
      return cubit.backToPick();
    }
    XUtils.safePop(context);
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<EditorCubit, EditorState>(
    listenWhen: (a, b) => a.step != b.step,
    listener: (context, state) {
      if (state.step == EditorStep.edit && widget.mode == EditorMode.remix) {
        final form = context.read<StickerFormCubit>();
        if (form.state.title.isEmpty) {
          form.change(
            StickerDetailsForm(
              title: context.l10n.remixOf(state.sticker!.displayTitle),
            ),
          );
        }
      }
      if (state.step == EditorStep.done) {
        context.toast(context.l10n.uploadedForReview);
        context.pushReplacement(RouteNames.sticker(state.resultSlug!));
      }
    },
    builder: (context, state) {
      final cubit = context.read<EditorCubit>();
      final Widget page = switch (state.step) {
        EditorStep.loading || EditorStep.done => _Plain(
          mode: widget.mode,
          child: const Padding(
            padding: EdgeInsets.all(Gap.xl),
            child: Center(child: BlobSpinner()),
          ),
        ),
        EditorStep.failed => _Plain(
          mode: widget.mode,
          child: _Failed(mode: widget.mode, state: state),
        ),
        EditorStep.pick => _Pick(state: state),
        EditorStep.edit || EditorStep.finish => Stack(
          children: [
            if (cubit.canGoBackToEditor)
              // Stays alive behind the last step: undo and every edit survive.
              Offstage(
                offstage: state.step == EditorStep.finish,
                child: TickerMode(
                  enabled: state.step == EditorStep.edit,
                  child: Scaffold(
                    resizeToAvoidBottomInset: false,
                    body: EditorSurface(
                      key: ValueKey(state.source ?? state.stored),
                      title: state.sticker == null
                          ? context.l10n.newSticker
                          : state.sticker!.displayTitle,
                      source: state.source,
                      document: state.stored?.document,
                      onDirty: (v) => _dirty.value = v,
                      onCancel: _leave,
                      onDesign: (design) => cubit.finish(
                        design,
                        context.read<StickerFormCubit>().state,
                      ),
                    ),
                  ),
                ),
              ),
            if (state.step == EditorStep.finish)
              _Finish(mode: widget.mode, state: state, onBack: _leave),
          ],
        ),
      };
      return PopScope(
        canPop:
            state.step != EditorStep.edit &&
            state.step != EditorStep.finish &&
            !state.sending,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _leave();
        },
        child: page,
      );
    },
  );
}

class _Plain extends StatelessWidget {
  const _Plain({required this.mode, required this.child});

  final EditorMode mode;
  final Widget child;

  @override
  Widget build(BuildContext context) => ZuneScaffold(
    title: mode == EditorMode.create
        ? context.l10n.titleUpload.toLowerCase()
        : _title(context, mode).toLowerCase(),
    slivers: [SliverToBoxAdapter(child: child)],
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.mode, required this.state});

  final EditorMode mode;
  final EditorState state;

  @override
  Widget build(BuildContext context) {
    final error = state.error!;
    // The sticker exists but its design can't be had.
    if (state.sticker != null && error.kind == ApiErrorKind.notFound) {
      return MessageView(
        icon: Assets.svgs.lucide.circleAlert,
        title: context.l10n.noDesignTitle,
        body: mode == EditorMode.remix
            ? context.l10n.noRemixBody
            : context.l10n.noDesignBody,
      );
    }
    return MessageView.error(
      context,
      error,
      onRetry: context.read<EditorCubit>().start,
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.state});

  final EditorState state;

  Future<void> _pick(BuildContext context, {bool camera = false}) async {
    final cubit = context.read<EditorCubit>();
    final picker = ImagePicker();
    final file = camera
        ? await picker.pickImage(source: ImageSource.camera)
        : await picker.pickMedia();
    if (file != null) await cubit.pick(file);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<EditorCubit>();
    final draft = state.draft;
    final problem = switch (state.problem) {
      null => null,
      PickProblem.gifTooBig => l10n.fileTooBig(3),
      PickProblem.videoTooBig => l10n.fileTooBig(12),
      PickProblem.imageTooBig => l10n.fileTooBig(2),
      PickProblem.unsupported => l10n.mediaUnsupported,
    };
    return _Plain(
      mode: EditorMode.create,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.pickMediaTitle, style: context.text.headlineLarge),
            const SizedBox(height: 12),
            Text(
              l10n.pickMediaBody,
              style: context.text.bodyLarge!.copyWith(
                color: context.blob.secondary,
              ),
            ),
            if (problem != null) ...[
              const SizedBox(height: Gap.m),
              Semantics(
                liveRegion: true,
                child: Text(
                  problem,
                  style: context.text.bodyLarge!.copyWith(
                    color: context.blob.danger,
                  ),
                ),
              ),
            ],
            const SizedBox(height: Gap.l),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                BlobButton(
                  label: l10n.chooseMedia,
                  icon: Assets.svgs.lucide.imagePlus,
                  kind: BlobButtonKind.primary,
                  busy: state.preparing,
                  onPressed: () => _pick(context),
                ),
                BlobButton(
                  label: l10n.takePhoto,
                  icon: Assets.svgs.lucide.camera,
                  kind: BlobButtonKind.quiet,
                  onPressed: state.preparing
                      ? null
                      : () => _pick(context, camera: true),
                ),
              ],
            ),
            if (draft != null) ...[
              const SizedBox(height: Gap.xl),
              Text(l10n.unsentTitle, style: context.text.headlineMedium),
              const SizedBox(height: Gap.m),
              Row(
                children: [
                  _Preview(design: draft.design, size: 112),
                  const SizedBox(width: Gap.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (draft.form.hasTitle)
                          Text(
                            draft.form.title,
                            style: context.text.titleLarge,
                          ),
                        const SizedBox(height: 8),
                        BlobButton(
                          label: l10n.continueLabel,
                          onPressed: () {
                            context.read<StickerFormCubit>().change(draft.form);
                            cubit.resumeDraft();
                          },
                        ),
                        TextButton(
                          onPressed: () async {
                            final sure = await confirmAction(
                              context,
                              title: l10n.discardDraftTitle,
                              body: l10n.discardDraftBody,
                              action: l10n.discard,
                            );
                            if (sure) await cubit.discardDraft();
                          },
                          child: Text(l10n.discard),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.design, required this.size});

  final Design design;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * .08),
    decoration: BoxDecoration(
      color: context.blob.surface,
      borderRadius: BorderRadius.circular(Corner.card),
    ),
    child: Image.memory(
      design.full,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      semanticLabel: context.l10n.stickerPreview,
    ),
  );
}

class _Finish extends StatelessWidget {
  const _Finish({
    required this.mode,
    required this.state,
    required this.onBack,
  });

  final EditorMode mode;
  final EditorState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = context.watch<StickerFormCubit>().state;
    final isNew = mode != EditorMode.compose;
    final files = state.design!.files.where((f) => !f.isStored).length;
    return ZuneScaffold(
      title: (isNew ? l10n.titleDetails : l10n.editPicture).toLowerCase(),
      onBack: onBack,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  state.error!.text(l10n),
                  style: context.text.bodyMedium!.copyWith(
                    color: context.blob.danger,
                  ),
                ),
              ),
            ),
          SubmitBar(
            label: state.sending
                ? state.sent < files
                      ? l10n.uploadingFile(state.sent + 1, files)
                      : l10n.saving
                : state.error != null
                ? l10n.tryAgain
                : l10n.sendForReview,
            busy: state.sending,
            missing: isNew ? missingDetails(context, form) : const [],
            onPressed: () => context.read<EditorCubit>().send(form),
          ),
        ],
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: SliverToBoxAdapter(
            child: IgnorePointer(
              ignoring: state.sending,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: _Preview(design: state.design!, size: 220)),
                  const SizedBox(height: Gap.l),
                  if (isNew)
                    const StickerDetailsFields()
                  else
                    NoticeBox(title: l10n.editSendsToReview),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
