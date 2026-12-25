import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_pack_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/services/whatsapp_pack_builder.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

typedef ClipChoice = ({Clip clip, bool withSound});

/// Keeps a selection inside a clip of [total] seconds and WhatsApp's limits.
/// Past the limit, the handle that moves pulls the other one along.
RangeValues limitTrim(RangeValues old, RangeValues now, double total) {
  final least = math.min(WhatsappPackBuilder.minSeconds, total);
  var (start, end) = (now.start, now.end);
  if ((now.start - old.start).abs() >= (now.end - old.end).abs()) {
    start = start.clamp(0, total - least);
    end = end.clamp(start + least, start + WhatsappPackBuilder.maxSeconds);
  } else {
    end = end.clamp(least, total);
    start = start.clamp(end - WhatsappPackBuilder.maxSeconds, end - least);
  }
  double tenth(double v) => (v * 10).round() / 10;
  return RangeValues(math.max(0, tenth(start)), math.min(total, tenth(end)));
}

/// Choose the part of a video or GIF that becomes the sticker.
class ClipTrimmer extends StatefulWidget {
  const ClipTrimmer({super.key, required this.item});

  final PackItem item;

  @override
  State<ClipTrimmer> createState() => _ClipTrimmerState();
}

class _ClipTrimmerState extends State<ClipTrimmer> {
  late final _total = ValueNotifier<double?>(widget.item.duration);
  late final _range = ValueNotifier(_initial(widget.item.duration ?? 10));
  late final _sound = ValueNotifier(widget.item.withSound);

  RangeValues _initial(double total) {
    final clip = widget.item.clip;
    final start = math.min(clip.start, math.max(0.0, total - .5));
    return RangeValues(start, math.min(total, start + clip.length));
  }

  /// The file itself knows its length best.
  void _loaded(double seconds) {
    if (seconds <= 0 || _total.value == seconds) return;
    _total.value = seconds;
    _range.value = _initial(seconds);
  }

  @override
  void dispose() {
    _total.dispose();
    _range.dispose();
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = widget.item.sticker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.trimBody,
          style: context.text.bodyLarge!.copyWith(
            color: context.blob.secondary,
          ),
        ),
        const SizedBox(height: Gap.m),
        SizedBox(
          height: math.min(260, MediaQuery.sizeOf(context).height * .3),
          child: s.stickerType == StickerType.video
              ? _VideoPreview(
                  url: ApiParse.absoluteUrl(
                    '/api/stickers/${s.id}/media/video',
                  )!,
                  poster: s.thumbUrl,
                  range: _range,
                  hasAudio: s.hasAudio,
                  onLoaded: _loaded,
                )
              : _GifPreview(
                  url: ApiParse.absoluteUrl('/api/stickers/${s.id}/media/gif')!,
                  range: _range,
                  onLoaded: _loaded,
                ),
        ),
        const SizedBox(height: Gap.m),
        ValueListenableBuilder(
          valueListenable: _total,
          builder: (context, total, _) => total == null
              ? const SizedBox(height: _Strip.height)
              : _Strip(
                  url: ApiParse.absoluteUrl(
                    '/api/stickers/${s.id}/whatsapp/strip',
                  )!,
                  total: total,
                  range: _range,
                ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder(
          valueListenable: _range,
          builder: (context, r, _) => Row(
            children: [
              Expanded(
                child: Text(
                  l10n.clipRange(
                    r.start.toStringAsFixed(1),
                    r.end.toStringAsFixed(1),
                  ),
                  style: context.text.bodyMedium!.copyWith(
                    color: context.blob.secondary,
                  ),
                ),
              ),
              Text(
                l10n.clipSeconds((r.end - r.start).toStringAsFixed(1)),
                style: context.text.titleMedium,
              ),
            ],
          ),
        ),
        if (s.hasAudio)
          ValueListenableBuilder(
            valueListenable: _sound,
            builder: (context, on, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.soundInPack, style: context.text.titleMedium),
              value: on,
              onChanged: (v) => _sound.value = v,
            ),
          ),
        const SizedBox(height: Gap.m),
        BlobButton(
          label: l10n.useThisPart,
          kind: BlobButtonKind.primary,
          expand: true,
          onPressed: () {
            final r = _range.value;
            Navigator.pop(context, (
              clip: (start: r.start, length: r.end - r.start),
              withSound: _sound.value,
            ));
          },
        ),
      ],
    );
  }
}

/// Frames of the whole clip with two handles on top.
class _Strip extends StatelessWidget {
  const _Strip({required this.url, required this.total, required this.range});

  static const height = 64.0;
  static const _frames = 12;

  final String url;
  final double total;
  final ValueNotifier<RangeValues> range;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      children: [
        // Not one wide picture, so time runs right to left in Urdu.
        Positioned.fill(
          left: _Handles.width / 2,
          right: _Handles.width / 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: context.blob.surface,
              child: Row(
                children: [
                  for (var i = 0; i < _frames; i++)
                    Expanded(
                      child: SizedBox.expand(
                        child: AppImage(
                          url,
                          fit: BoxFit.cover,
                          alignment: Alignment(-1 + 2 * i / (_frames - 1), 0),
                          loading: const SizedBox.shrink(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: height,
              rangeTrackShape: _Window(
                ink: context.blob.ink,
                shade: context.blob.paper.withValues(alpha: .72),
              ),
              rangeThumbShape: _Handles(
                ink: context.blob.ink,
                grip: context.blob.paper,
              ),
              overlayShape: SliderComponentShape.noOverlay,
              rangeValueIndicatorShape:
                  const PaddleRangeSliderValueIndicatorShape(),
              showValueIndicator: ShowValueIndicator.never,
              minThumbSeparation: 0,
            ),
            child: ValueListenableBuilder(
              valueListenable: range,
              builder: (context, r, _) => RangeSlider(
                max: total,
                values: RangeValues(
                  r.start.clamp(0, total),
                  r.end.clamp(0, total),
                ),
                semanticFormatterCallback: (v) =>
                    context.l10n.clipSeconds(v.toStringAsFixed(1)),
                onChanged: (now) =>
                    range.value = limitTrim(range.value, now, total),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Fades what is cut off and frames what stays.
class _Window extends RangeSliderTrackShape {
  const _Window({required this.ink, required this.shade});

  final Color ink;
  final Color shade;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => Rect.fromLTRB(
    offset.dx + _Handles.width / 2,
    offset.dy,
    offset.dx + parentBox.size.width - _Handles.width / 2,
    offset.dy + parentBox.size.height,
  );

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double>? enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
    double additionalActiveTrackHeight = 2,
  }) {
    final all = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    final kept = Rect.fromLTRB(
      math.min(startThumbCenter.dx, endThumbCenter.dx),
      all.top,
      math.max(startThumbCenter.dx, endThumbCenter.dx),
      all.bottom,
    );
    final canvas = context.canvas;
    final cut = Paint()..color = shade;
    canvas
      ..drawRect(Rect.fromLTRB(all.left, all.top, kept.left, all.bottom), cut)
      ..drawRect(Rect.fromLTRB(kept.right, all.top, all.right, all.bottom), cut)
      ..drawRect(
        kept.deflate(1.5),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }
}

class _Handles extends RangeSliderThumbShape {
  const _Handles({required this.ink, required this.grip});

  static const width = 24.0;

  final Color ink;
  final Color grip;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(width, _Strip.height);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool isOnTop = false,
    required SliderThemeData sliderTheme,
    TextDirection? textDirection,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final grow = activationAnimation.value * 2;
    final canvas = context.canvas;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center,
            width: 16 + grow * 2,
            height: _Strip.height,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = ink,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 3, height: 22),
          const Radius.circular(2),
        ),
        Paint()..color = grip,
      );
  }
}

/// Plays the chosen part over and over, silent until asked.
class _VideoPreview extends StatefulWidget {
  const _VideoPreview({
    required this.url,
    required this.poster,
    required this.range,
    required this.hasAudio,
    required this.onLoaded,
  });

  final String url;
  final String? poster;
  final ValueNotifier<RangeValues> range;
  final bool hasAudio;
  final ValueChanged<double> onLoaded;

  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<_VideoPreview> {
  late final _player = VideoPlayerController.networkUrl(
    Uri.parse(widget.url),
    httpHeaders: AppImage.headersFor(widget.url),
  );
  late final Future<void> _ready = _start();
  late RangeValues _last = widget.range.value;
  Timer? _settle;
  bool _seeking = false;

  static Duration _at(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  Future<void> _start() async {
    await _player.initialize();
    if (!mounted) return;
    widget.onLoaded(_player.value.duration.inMilliseconds / 1000);
    await _player.setVolume(0);
    await _seek(widget.range.value.start);
    if (!mounted) return;
    _player.addListener(_loop);
    widget.range.addListener(_moved);
    if (!MediaQuery.disableAnimationsOf(context)) await _player.play();
  }

  Future<void> _seek(double seconds) async {
    _seeking = true;
    await _player.seekTo(_at(seconds));
    _seeking = false;
  }

  void _loop() {
    if (_seeking || _settle != null) return;
    final v = _player.value;
    final r = widget.range.value;
    if (v.position >= _at(r.end) || v.isCompleted) {
      _seek(r.start).then((_) {
        if (mounted && v.isPlaying | v.isCompleted) _player.play();
      });
    }
  }

  /// Shows the frame under the handle that moves, then plays from the start.
  void _moved() {
    final now = widget.range.value;
    final edge = now.start != _last.start ? now.start : now.end;
    _last = now;
    if (!_seeking) _seek(edge);
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 450), () {
      _settle = null;
      _seek(widget.range.value.start);
    });
  }

  @override
  void dispose() {
    _settle?.cancel();
    widget.range.removeListener(_moved);
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready,
    builder: (context, snap) {
      if (snap.hasError || snap.connectionState != ConnectionState.done) {
        return Stack(
          fit: StackFit.expand,
          children: [
            AppImage(widget.poster),
            if (!snap.hasError) const Center(child: BlobSpinner()),
          ],
        );
      }
      return ValueListenableBuilder(
        valueListenable: _player,
        builder: (context, v, _) => Stack(
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Corner.media),
                child: AspectRatio(
                  aspectRatio: v.aspectRatio,
                  child: VideoPlayer(_player),
                ),
              ),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Row(
                children: [
                  if (widget.hasAudio) ...[
                    BlobIconButton(
                      filled: true,
                      icon: v.volume > 0
                          ? Assets.svgs.lucide.volume2
                          : Assets.svgs.lucide.volumeX,
                      label: v.volume > 0
                          ? context.l10n.mute
                          : context.l10n.unmute,
                      onPressed: () => _player.setVolume(v.volume > 0 ? 0 : 1),
                    ),
                    const SizedBox(width: 8),
                  ],
                  BlobIconButton(
                    filled: true,
                    icon: v.isPlaying
                        ? Assets.svgs.lucide.pause
                        : Assets.svgs.lucide.play,
                    label: v.isPlaying ? context.l10n.pause : context.l10n.play,
                    onPressed: v.isPlaying ? _player.pause : _player.play,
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

/// Steps through the frames of a GIF, which no player can seek in.
class _GifPreview extends StatefulWidget {
  const _GifPreview({
    required this.url,
    required this.range,
    required this.onLoaded,
  });

  final String url;
  final ValueNotifier<RangeValues> range;
  final ValueChanged<double> onLoaded;

  @override
  State<_GifPreview> createState() => _GifPreviewState();
}

class _GifPreviewState extends State<_GifPreview> {
  final _shown = ValueNotifier<ui.Image?>(null);
  final _frames = <({ui.Image image, double at})>[];
  double _total = 0;
  Timer? _tick;
  final _clock = Stopwatch();
  late final Future<void> _ready = _load();

  Future<void> _load() async {
    final file = await StickersRepo.file(widget.url);
    if (file.data == null) throw StateError('GIF not loaded');
    final codec = await ui.instantiateImageCodec(file.data!, targetWidth: 280);
    // Enough to choose by, without filling the memory.
    final step = (codec.frameCount / 100).ceil();
    for (var i = 0; i < codec.frameCount && mounted; i++) {
      final f = await codec.getNextFrame();
      i % step == 0
          ? _frames.add((image: f.image, at: _total))
          : f.image.dispose();
      // Browsers and ffmpeg show frames without a time for a tenth of a second.
      final ms = f.duration.inMilliseconds;
      _total += (ms <= 10 ? 100 : ms) / 1000;
    }
    codec.dispose();
    if (!mounted) return _drop();
    widget.onLoaded(_total);
    widget.range.addListener(_restart);
    _show(widget.range.value.start);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _clock.start();
      _tick = Timer.periodic(const Duration(milliseconds: 40), (_) {
        final r = widget.range.value;
        final at = _clock.elapsedMilliseconds / 1000;
        _show(r.start + at % math.max(.1, r.end - r.start));
      });
    }
  }

  void _restart() {
    _clock.reset();
    _show(widget.range.value.start);
  }

  void _show(double at) {
    if (_frames.isEmpty) return;
    _shown.value = _frames
        .lastWhere((f) => f.at <= at, orElse: () => _frames.first)
        .image;
  }

  void _drop() {
    for (final f in _frames) {
      f.image.dispose();
    }
    _frames.clear();
  }

  @override
  void dispose() {
    _tick?.cancel();
    widget.range.removeListener(_restart);
    super.dispose();
    _shown.dispose();
    _drop();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready,
    builder: (context, snap) =>
        snap.connectionState != ConnectionState.done || snap.hasError
        ? snap.hasError
              ? AppImage(widget.url)
              : const Center(child: BlobSpinner())
        : ClipRRect(
            borderRadius: BorderRadius.circular(Corner.media),
            child: ValueListenableBuilder(
              valueListenable: _shown,
              builder: (_, image, _) => RawImage(image: image),
            ),
          ),
  );
}
