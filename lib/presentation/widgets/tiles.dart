import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/data/models/categories/category_model.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sticker resting on a blob that changes shape under the finger.
class StickerWell extends StatelessWidget {
  const StickerWell({
    super.key,
    required this.id,
    required this.imageUrl,
    this.pressed = false,
    this.selected = false,
    this.type = StickerType.image,
    this.hasAudio = false,
  });

  final String id;
  final String? imageUrl;
  final bool pressed;
  final bool selected;
  final StickerType type;
  final bool hasAudio;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.normal);
    final active = pressed || selected;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final side = box.maxWidth;
          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Motion.curve,
                decoration: ShapeDecoration(
                  shape: BlobBorder.of(id, shift: active ? 2 : 0),
                  color: selected ? null : context.blob.surface,
                  gradient: selected ? BlobTokens.gradient : null,
                ),
              ),
              Padding(
                padding: EdgeInsets.all(side * .06),
                child: AnimatedScale(
                  duration: duration,
                  curve: Motion.curve,
                  scale: active ? 1.06 : 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Corner.media),
                    child: AppImage(imageUrl, decodeWidth: side),
                  ),
                ),
              ),
              if (type != StickerType.image)
                PositionedDirectional(
                  start: 4,
                  top: 4,
                  child: _TypeBadge(type: type, hasAudio: hasAudio),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type, required this.hasAudio});

  final StickerType type;
  final bool hasAudio;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: context.blob.ink,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: type == StickerType.gif
          ? Text(
              'GIF',
              textScaler: TextScaler.noScaling,
              style: context.text.labelSmall!.copyWith(
                color: context.blob.paper,
              ),
            )
          : AppIcon(
              hasAudio ? Assets.svgs.lucide.volume2 : Assets.svgs.lucide.film,
              size: 15,
              color: context.blob.paper,
            ),
    ),
  );
}

/// Title and one quiet line, with room for a trailing button.
class TileCaption extends StatelessWidget {
  const TileCaption({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(title, maxLines: 1, style: context.text.titleSmall),
              if (subtitle != null && subtitle!.isNotEmpty)
                NameText(subtitle!, maxLines: 1, style: context.text.bodySmall),
            ],
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

class FavouriteButton extends StatelessWidget {
  const FavouriteButton({
    super.key,
    required this.subject,
    required this.loaded,
    required this.name,
    this.size = 48,
    this.filled = false,
  });

  final SubjectKey subject;

  /// What the server said when the item was loaded.
  final bool loaded;

  /// Read out, so a list of hearts can be told apart.
  final String name;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final on = context.select(
      (LibraryCubit c) => c.state.isFavourite(subject, loaded: loaded),
    );
    return LiquidBurst(
      key: ValueKey(subject),
      on: on,
      child: BlobIconButton(
        icon: Assets.svgs.lucide.heart,
        label: context.l10n.favouriteNamed(name),
        toggles: true,
        selected: on,
        filled: filled,
        size: size,
        onPressed: () => LibraryActions.favourite(context, subject, !on),
      ),
    );
  }
}

class StickerTile extends StatelessWidget {
  const StickerTile({
    super.key,
    required this.sticker,
    this.onTap,
    this.heroTag,
    this.status,
  });

  final StickerModel sticker;

  /// Opens the sticker when null.
  final VoidCallback? onTap;
  final Object? heroTag;

  /// Replaces the author line, for the user's own uploads.
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final tag = heroTag ?? 'sticker-${s.id}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressBuilder(
          label: [s.displayTitle, ?s.author].join(', '),
          longPressHint: context.l10n.moreActions,
          onTap: onTap ?? () => LibraryActions.openSticker(context, s, tag),
          onLongPress: () => LibraryActions.stickerMenu(context, s),
          builder: (context, pressed) => Hero(
            tag: tag,
            child: Material(
              type: MaterialType.transparency,
              child: StickerWell(
                id: s.id,
                imageUrl: s.previewUrl,
                pressed: pressed,
                type: s.type,
                hasAudio: s.hasAudio,
              ),
            ),
          ),
        ),
        TileCaption(
          title: s.displayTitle,
          subtitle:
              status ??
              s.author ??
              CategoryModel.labelOf(
                context.l10n,
                s.categorySlug,
                s.categoryName,
              ),
          trailing: status != null
              ? null
              : FavouriteButton(
                  subject: (type: SubjectType.sticker, id: s.id),
                  loaded: s.favourited,
                  name: s.displayTitle,
                ),
        ),
      ],
    );
  }
}

/// Up to five stickers of the collection, piled on one blob.
class CollectionCollage extends StatelessWidget {
  const CollectionCollage({
    super.key,
    required this.id,
    required this.urls,
    this.pressed = false,
  });

  final String id;
  final List<String> urls;
  final bool pressed;

  /// Centre x, centre y, size (fractions), rotation in turns.
  static const _spots = [
    [.5, .5, .56, 0.0],
    [.24, .3, .42, -.03],
    [.77, .27, .42, .035],
    [.26, .75, .4, .03],
    [.76, .76, .4, -.035],
  ];

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final shown = urls.take(5).toList();
        return Stack(
          children: [
            Positioned.fill(
              child: AnimatedContainer(
                duration: Motion.of(context, Motion.normal),
                curve: Motion.curve,
                decoration: ShapeDecoration(
                  shape: BlobBorder.of(id, shift: pressed ? 2 : 0),
                  color: context.blob.surface,
                ),
              ),
            ),
            if (shown.isEmpty)
              Center(
                child: AppIcon(
                  Assets.svgs.lucide.layers,
                  size: 32,
                  color: context.blob.secondary,
                ),
              ),
            // Reversed, so the first sticker ends up in front.
            for (var i = shown.length - 1; i >= 0; i--)
              PositionedDirectional(
                start: (_spots[i][0] - _spots[i][2] / 2) * w,
                top: (_spots[i][1] - _spots[i][2] / 2) * w,
                width: _spots[i][2] * w,
                height: _spots[i][2] * w,
                child: AnimatedRotation(
                  duration: Motion.of(context, Motion.normal),
                  curve: Motion.curve,
                  turns: pressed ? -_spots[i][3] : _spots[i][3],
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AppImage(shown[i], decodeWidth: w * _spots[i][2]),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class CollectionTile extends StatelessWidget {
  const CollectionTile({super.key, required this.collection});

  final CollectionModel collection;

  @override
  Widget build(BuildContext context) {
    final c = collection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressBuilder(
          label: '${c.displayTitle}, ${context.l10n.itemCount(c.itemCount)}',
          onTap: () => LibraryActions.open(
            context,
            SubjectType.collection,
            c.slug ?? c.id,
          ),
          builder: (context, pressed) => CollectionCollage(
            id: c.id,
            urls: c.previewUrls,
            pressed: pressed,
          ),
        ),
        TileCaption(
          title: c.displayTitle,
          subtitle: context.l10n.itemCount(c.itemCount),
          trailing: FavouriteButton(
            subject: (type: SubjectType.collection, id: c.id),
            loaded: c.favourited,
            name: c.displayTitle,
          ),
        ),
      ],
    );
  }
}

/// A sheet of paper. Packs show a second sheet behind it.
class PrintPaper extends StatelessWidget {
  const PrintPaper({
    super.key,
    required this.url,
    this.isPack = false,
    this.pressed = false,
    this.selected = false,
    this.status,
  });

  final String? url;
  final bool isPack;
  final bool pressed;
  final bool selected;

  /// Shown instead of a picture that isn't ready.
  final String? status;

  Widget _sheet(BuildContext context, Widget child, {bool front = true}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: selected && front
              ? Border.all(color: context.blob.pinkText, width: 3)
              : Border.all(color: context.blob.divider),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(9), child: child),
      );

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 3 / 4,
    child: AnimatedScale(
      duration: Motion.of(context, Motion.normal),
      curve: Motion.curve,
      scale: pressed ? .97 : 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isPack)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
              child: AnimatedRotation(
                duration: Motion.of(context, Motion.normal),
                curve: Motion.curve,
                turns: pressed ? .03 : .015,
                child: _sheet(context, const SizedBox.expand(), front: false),
              ),
            ),
          Padding(
            padding: isPack
                ? const EdgeInsets.fromLTRB(2, 14, 16, 4)
                : const EdgeInsets.all(4),
            child: _sheet(
              context,
              status != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          status!,
                          textAlign: TextAlign.center,
                          style: context.text.labelMedium!.copyWith(
                            color: Colors.black,
                          ),
                        ),
                      ),
                    )
                  : AppImage(
                      url,
                      decodeWidth: 240,
                      loading: const Skeleton(shape: RoundedRectangleBorder()),
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}

class PrintTile extends StatelessWidget {
  const PrintTile({super.key, required this.print, this.showStatus = false});

  final PrintModel print;
  final bool showStatus;

  static String? statusText(BuildContext context, PrintModel p) => p.isReady
      ? null
      : p.isFailed
      ? context.l10n.printFailed
      : context.l10n.printPending;

  static String countText(BuildContext context, PrintModel p) => p.count == null
      ? ''
      : p.kind == PrintKind.pack
      ? context.l10n.sheetCount(p.count!)
      : context.l10n.stickerCount(p.count!);

  @override
  Widget build(BuildContext context) {
    final p = print;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressBuilder(
          label: '${p.displayTitle}, ${countText(context, p)}',
          onTap: () => LibraryActions.open(
            context,
            p.kind.subject,
            // Unfinished prints can't be found by name yet.
            p.isReady ? p.slug ?? p.id : p.id,
          ),
          builder: (context, pressed) => PrintPaper(
            url: p.previewUrl,
            isPack: p.kind == PrintKind.pack,
            pressed: pressed,
            status: statusText(context, p),
          ),
        ),
        TileCaption(
          title: p.displayTitle,
          subtitle: [
            countText(context, p),
            if (p.author != null && !showStatus) p.author!,
          ].where((s) => s.isNotEmpty).join(' · '),
          trailing: showStatus
              ? null
              : FavouriteButton(
                  subject: (type: p.kind.subject, id: p.id),
                  loaded: p.favourited,
                  name: p.displayTitle,
                ),
        ),
      ],
    );
  }
}

/// One row of a mixed list, drawn as whatever it is.
class LibraryTile extends StatelessWidget {
  const LibraryTile({
    super.key,
    required this.item,
    this.onRemove,
    this.favourited,
  });

  final LibraryItem item;
  final VoidCallback? onRemove;

  /// Shows a heart when not null.
  final bool? favourited;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final tag = 'item-${i.type.api}-${i.id}';
    final l10n = context.l10n;
    final subtitle = switch (i.type) {
      SubjectType.sticker => i.author ?? '',
      SubjectType.collection => l10n.typeCollection,
      SubjectType.sheet => l10n.typeSheet,
      SubjectType.pack => l10n.typePack,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressBuilder(
          label: [i.title, subtitle].where((s) => s.isNotEmpty).join(', '),
          onTap: () => i.type == SubjectType.sticker
              ? LibraryActions.openSticker(context, i.toSticker(), tag)
              : LibraryActions.open(context, i.type, i.slug ?? i.id),
          onLongPress: i.type == SubjectType.sticker
              ? () => LibraryActions.stickerMenu(context, i.toSticker())
              : null,
          builder: (context, pressed) => switch (i.type) {
            SubjectType.sticker => Hero(
              tag: tag,
              child: Material(
                type: MaterialType.transparency,
                child: StickerWell(
                  id: i.id,
                  imageUrl: i.thumbUrl,
                  pressed: pressed,
                  type: i.stickerType,
                  hasAudio: i.hasAudio,
                ),
              ),
            ),
            SubjectType.collection => CollectionCollage(
              id: i.id,
              urls: [?i.thumbUrl],
              pressed: pressed,
            ),
            // Square cell, so paper is centred in it.
            _ => AspectRatio(
              aspectRatio: 1,
              child: Center(
                child: PrintPaper(
                  url: i.thumbUrl,
                  isPack: i.type == SubjectType.pack,
                  pressed: pressed,
                ),
              ),
            ),
          },
        ),
        TileCaption(
          title: i.title,
          subtitle: subtitle,
          trailing: onRemove != null
              ? BlobIconButton(
                  icon: Assets.svgs.lucide.x,
                  label: l10n.removeNamed(i.title),
                  onPressed: onRemove,
                )
              : favourited == null
              ? null
              : FavouriteButton(
                  subject: (type: i.type, id: i.id),
                  loaded: favourited!,
                  name: i.title,
                ),
        ),
      ],
    );
  }
}
