import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// The best ready version of a sticker: video, GIF or still.
class StickerMediaView extends StatelessWidget {
  const StickerMediaView({super.key, required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final video = s.mediaUrl('video');
    final still = s.mediaUrl('image') ?? s.previewUrl;
    // A GIF starts moving by itself, so it waits when less motion is wanted.
    final gif = MediaQuery.disableAnimationsOf(context)
        ? null
        : s.mediaUrl('gif');
    if (video != null) {
      return _VideoSticker(
        url: video,
        poster: s.previewUrl,
        hasAudio: s.hasAudio,
        label: s.displayTitle,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.media),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Already in the image cache from the grid.
          if (s.previewUrl != still || gif != null) AppImage(s.previewUrl),
          AppImage(gif ?? still, label: s.displayTitle),
        ],
      ),
    );
  }
}

class _VideoSticker extends StatefulWidget {
  const _VideoSticker({
    required this.url,
    required this.poster,
    required this.hasAudio,
    required this.label,
  });

  final String url;
  final String? poster;
  final bool hasAudio;
  final String label;

  @override
  State<_VideoSticker> createState() => _VideoStickerState();
}

class _VideoStickerState extends State<_VideoSticker> {
  late final _player = VideoPlayerController.networkUrl(
    Uri.parse(widget.url),
    httpHeaders: AppImage.headersFor(widget.url),
  );
  late final Future<void> _ready = _start();

  Future<void> _start() async {
    await _player.initialize();
    await _player.setLooping(true);
    // Never surprise anyone with sound.
    await _player.setVolume(0);
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      await _player.play();
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready,
    builder: (context, snap) {
      if (snap.hasError) return AppImage(widget.poster, label: widget.label);
      if (snap.connectionState != ConnectionState.done) {
        return Stack(
          fit: StackFit.expand,
          children: [
            AppImage(widget.poster),
            const Center(child: BlobSpinner()),
          ],
        );
      }
      return ValueListenableBuilder(
        valueListenable: _player,
        builder: (context, value, _) => Stack(
          children: [
            Center(
              child: Semantics(
                label: widget.label,
                image: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Corner.media),
                  child: AspectRatio(
                    aspectRatio: value.aspectRatio,
                    child: VideoPlayer(_player),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Row(
                children: [
                  if (widget.hasAudio)
                    BlobIconButton(
                      filled: true,
                      icon: value.volume > 0
                          ? Assets.svgs.lucide.volume2
                          : Assets.svgs.lucide.volumeX,
                      label: value.volume > 0
                          ? context.l10n.mute
                          : context.l10n.unmute,
                      onPressed: () =>
                          _player.setVolume(value.volume > 0 ? 0 : 1),
                    ),
                  const SizedBox(width: 8),
                  BlobIconButton(
                    filled: true,
                    icon: value.isPlaying
                        ? Assets.svgs.lucide.pause
                        : Assets.svgs.lucide.play,
                    label: value.isPlaying
                        ? context.l10n.pause
                        : context.l10n.play,
                    onPressed: value.isPlaying ? _player.pause : _player.play,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
