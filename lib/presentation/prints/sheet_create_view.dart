import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:blob_editor/blob_editor.dart';
import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/configs/remote/api/prints/prints_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/pickers/selection_cubit.dart';
import 'package:blob_flutter/presentation/pickers/sticker_picker.dart';
import 'package:blob_flutter/presentation/prints/print_name_view.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Pick stickers → lay them out → name the sheet.
class SheetCreateView extends StatelessWidget {
  const SheetCreateView({super.key});

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.newSheet,
    needsUpload: true,
    child: BlocProvider(
      create: (_) => SelectionCubit<StickerModel>(
        idOf: (s) => s.id,
        max: PrintModel.maxSheetStickers,
      ),
      child: Builder(
        builder: (context) => StickerPicker(
          title: context.l10n.newSheet,
          intro: Padding(
            padding: const EdgeInsets.only(bottom: Gap.m),
            child: Text(
              context.l10n.pickForSheet(PrintModel.maxSheetStickers),
              style: context.text.bodyLarge,
            ),
          ),
          bottom: BlocBuilder<SelectionCubit<StickerModel>, List<StickerModel>>(
            builder: (context, picked) => BlobButton(
              label: picked.isEmpty
                  ? context.l10n.arrange
                  : context.l10n.arrangeCount(picked.length),
              kind: BlobButtonKind.primary,
              expand: true,
              onPressed: picked.isEmpty
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _LayoutPage(stickers: picked),
                      ),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LayoutPage extends StatefulWidget {
  const _LayoutPage({required this.stickers});

  final List<StickerModel> stickers;

  @override
  State<_LayoutPage> createState() => _LayoutPageState();
}

class _LayoutPageState extends State<_LayoutPage> {
  final _dirty = ValueNotifier(false);

  /// The layout draws these but leaves them to us.
  final _images = <ui.Image>[];

  @override
  void dispose() {
    _dirty.dispose();
    // The layout below is still mounted here; it goes in the same frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final image in _images) {
        image.dispose();
      }
    });
    super.dispose();
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    if (_dirty.value) {
      final sure = await confirmAction(
        context,
        title: context.l10n.discardTitle,
        body: context.l10n.discardEditBody,
        action: context.l10n.discard,
      );
      if (!sure) return;
    }
    if (mounted) navigator.pop();
  }

  Future<ui.Image?> _image(String id) async {
    final url = ApiParse.absoluteUrl('/api/stickers/$id/media/image')!;
    final done = Completer<ui.Image?>();
    final stream = AppImage.provider(url).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!done.isCompleted && mounted) {
          final image = info.image.clone();
          _images.add(image);
          done.complete(image);
        } else if (!done.isCompleted) {
          done.complete(null);
        }
        info.dispose();
        stream.removeListener(listener);
      },
      onError: (_, _) {
        if (!done.isCompleted) done.complete(null);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _leave();
    },
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: PrintLayout(
        title: Text(
          context.l10n.newSheet,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.titleMedium,
        ),
        exportLabel: context.l10n.next,
        cancelLabel: context.l10n.back,
        onDirtyChange: (v) => _dirty.value = v,
        assets: [
          for (final s in widget.stickers)
            PrintAssetMeta(
              id: s.id,
              label: s.displayTitle,
              thumbUrl: s.previewUrl,
            ),
        ],
        resolveAsset: _image,
        primary: BlobTokens.pink,
        secondary: BlobTokens.coral,
        onPrimary: BlobTokens.onGradient,
        onSecondary: BlobTokens.onGradient,
        themeMode: Theme.of(context).brightness == Brightness.dark
            ? BlobThemeMode.dark
            : BlobThemeMode.light,
        onCancel: _leave,
        onExport: (payload) {
          final used = {for (final i in payload.document.items) i.assetId};
          if (used.isEmpty) {
            return context.toastProblem(context.l10n.sheetIsEmpty);
          }
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BlocProvider(
                create: (_) => SubmitCubit(),
                child: _NameSheet(
                  payload: payload,
                  stickers: [
                    for (final s in widget.stickers)
                      if (used.contains(s.id)) s,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _NameSheet extends StatelessWidget {
  const _NameSheet({required this.payload, required this.stickers});

  final PrintExportPayload payload;
  final List<StickerModel> stickers;

  Future<void> _create(
    BuildContext context,
    String name,
    String description, {
    bool acknowledged = false,
  }) async {
    final router = GoRouter.of(context);
    final r = await context.read<SubmitCubit>().submit(
      () => PrintsRepo.createSheet(
        name: name,
        description: description,
        document: payload.document.toJson(),
        stickerIds: [for (final s in stickers) s.id],
        acknowledgeNonPublic: acknowledged,
      ),
    );
    if (r == null || !context.mounted) return;
    if (r.error?.code == 'ACK_NON_PUBLIC') {
      final ok = await confirmAction(
        context,
        title: context.l10n.nonPublicTitle,
        body: context.l10n.nonPublicBody,
        action: context.l10n.makePublicSheet,
      );
      if (ok && context.mounted) {
        await _create(context, name, description, acknowledged: true);
      }
      return;
    }
    final made = r.data;
    if (made == null) return;
    // Close the naming and layout pages, then swap the picker for the sheet.
    Navigator.of(context)
      ..pop()
      ..pop();
    router.pushReplacement(RouteNames.sheet(made.id));
  }

  @override
  Widget build(BuildContext context) => PrintNameView(
    title: context.l10n.titleName,
    action: context.l10n.createSheet,
    preview: Image.memory(
      Uint8List.fromList(payload.previewPng),
      semanticLabel: context.l10n.sheetPreview,
    ),
    onCreate: (name, description) => _create(context, name, description),
  );
}
