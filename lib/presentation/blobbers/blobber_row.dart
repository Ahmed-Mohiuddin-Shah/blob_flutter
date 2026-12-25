import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blobatar.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:flutter/material.dart';

/// A blobber with a few of their stickers next to the name.
class BlobberRow extends StatelessWidget {
  const BlobberRow({super.key, required this.blobber});

  final BlobberModel blobber;

  @override
  Widget build(BuildContext context) {
    final b = blobber;
    return PressBuilder(
      label: b.displayTitle,
      onTap: () => context.pushOrPopTo(
        b.slug == null
            ? RouteNames.blobberId(b.id)
            : RouteNames.blobber(b.slug!),
      ),
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: Motion.of(context, Motion.fast),
        alignment: AlignmentDirectional.centerStart.resolve(
          Directionality.of(context),
        ),
        child: Row(
          children: [
            Blobatar(
              username: b.username ?? b.displayTitle,
              imageUrl: b.profile.avatarUrl,
              size: 84,
            ),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameText(
                    b.displayTitle,
                    maxLines: 2,
                    style: context.text.headlineSmall,
                  ),
                  if (b.stickers.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final s in b.stickers.take(4))
                          Flexible(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 52),
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: StickerWell(
                                id: s.id,
                                imageUrl: s.thumbUrl,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
