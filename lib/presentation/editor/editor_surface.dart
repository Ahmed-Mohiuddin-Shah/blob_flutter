import 'package:blob_editor/blob_editor.dart';
import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/composition/composition_repo.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/services/media_prepare.dart';
import 'package:flutter/material.dart';

/// The `blob_editor` widget in BLOB's own types and colours. The only place
/// that knows the package's sticker editor.
class EditorSurface extends StatelessWidget {
  const EditorSurface({
    super.key,
    required this.title,
    required this.onDesign,
    required this.onCancel,
    required this.onDirty,
    this.source,
    this.document,
  });

  /// Replaces the package editor in widget tests.
  @visibleForTesting
  static Widget Function(EditorSurface surface)? testBuilder;

  final String title;
  final XFile? source;
  final Map<String, dynamic>? document;
  final Future<void> Function(Design design) onDesign;
  final VoidCallback onCancel;
  final ValueChanged<bool> onDirty;

  static bool _isVideo(Map<String, dynamic>? document) {
    final objects = document?['objects'];
    return objects is List &&
        objects.any((o) => o is Map && o['kind'] == 'video');
  }

  @override
  Widget build(BuildContext context) {
    final fake = testBuilder;
    if (fake != null) return fake(this);
    final l10n = context.l10n;
    return BlobEditor(
      sourceFile: source,
      document: document,
      resolveAsset: CompositionRepo.asset,
      prepareAsset: (file) async {
        try {
          return await MediaPrepare.prepare(file);
        } on MediaTooBig catch (e) {
          throw BlobEditorException(
            l10n.fileTooBig(MediaLimits.of(e.type) ~/ (1024 * 1024)),
          );
        } on MediaUnsupported {
          throw BlobEditorException(l10n.mediaUnsupported);
        }
      },
      // The package's own limit stays for GIFs; only a video is longer.
      maxDurationMs: _isVideo(document) || _pickedVideo
          ? MediaLimits.videoDuration.inMilliseconds
          : 10000,
      primary: BlobTokens.pink,
      onPrimary: BlobTokens.onGradient,
      secondary: BlobTokens.coral,
      onSecondary: BlobTokens.onGradient,
      themeMode: Theme.of(context).brightness == Brightness.dark
          ? BlobThemeMode.dark
          : BlobThemeMode.light,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.titleMedium,
      ),
      exportLabel: l10n.next,
      cancelLabel: l10n.back,
      onCancel: onCancel,
      onDirtyChange: onDirty,
      onExport: (payload) => onDesign(
        Design(
          document: payload.document.toJson(),
          files: [
            for (final a in payload.assets)
              DesignFile(
                id: a.id,
                file: a.file,
                role: a.role.name,
                width: a.width,
                height: a.height,
              ),
          ],
          chat: payload.chat,
          thumbnail: payload.thumbnail,
          full: payload.full,
          mask: payload.mask,
        ),
      ),
    );
  }

  bool get _pickedVideo {
    final name = (source?.name ?? '').toLowerCase();
    return source?.mimeType == 'video/mp4' || name.endsWith('.mp4');
  }
}
