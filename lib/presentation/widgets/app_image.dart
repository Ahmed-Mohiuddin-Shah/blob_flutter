import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Network picture from BLOB. Signed-in requests can see private and pending
/// media; the token only ever goes to our own host.
class AppImage extends StatelessWidget {
  const AppImage(
    this.url, {
    super.key,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.label,
    this.decodeWidth,
    this.loading,
  });

  final String? url;
  final BoxFit fit;
  final Alignment alignment;
  final String? label;

  /// Decode at this logical width to save memory in grids.
  final double? decodeWidth;

  /// Shown until the picture arrives, for the ones that take seconds.
  final Widget? loading;

  @visibleForTesting
  static ImageProvider Function(String url)? testProvider;

  static Map<String, String> headersFor(String url) {
    final token = secureStorage.cachedAccessToken;
    final target = Uri.tryParse(url);
    final base = Uri.parse(EnvConfigs.baseUrl);
    final ours =
        target?.scheme == base.scheme && target?.authority == base.authority;
    return {if (ours && token != null) 'Authorization': 'Bearer $token'};
  }

  static ImageProvider provider(String url) =>
      testProvider?.call(url) ??
      CachedNetworkImageProvider(url, headers: headersFor(url));

  @override
  Widget build(BuildContext context) {
    final src = url;
    if (src == null || src.isEmpty) return _missing(context);
    final width = decodeWidth;
    var image = provider(src);
    if (width != null) {
      image = ResizeImage(
        image,
        width: (width * MediaQuery.devicePixelRatioOf(context)).round(),
        policy: ResizeImagePolicy.fit,
        allowUpscaling: false,
      );
    }
    return Image(
      image: image,
      fit: fit,
      alignment: alignment,
      semanticLabel: label,
      excludeFromSemantics: label == null,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, sync) => sync
          ? child
          : frame == null && loading != null
          ? loading!
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: Motion.of(context, Motion.normal),
              child: child,
            ),
      errorBuilder: (context, _, _) => _missing(context),
    );
  }

  Widget _missing(BuildContext context) => Center(
    child: AppIcon(
      Assets.svgs.lucide.image,
      size: 28,
      color: context.blob.secondary,
    ),
  );
}
