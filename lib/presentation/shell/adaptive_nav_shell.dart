import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/repositories/preferences/shared_prefs.dart';
import 'package:blob_flutter/logic/app_settings/app_settings_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/liquid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Bottom bar in portrait, side rail in landscape.
class AdaptiveNavShell extends StatelessWidget {
  const AdaptiveNavShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final icons = Assets.svgs.lucide;
    final landscape = XUtils.isLandscape(context);
    final items = [
      for (final (i, (icon, label)) in [
        // The smiling sticker from the logo.
        (null, l10n.stickers),
        (icons.user, l10n.blobbers),
        (icons.printer, l10n.prints),
        (icons.layers, l10n.collections),
        (icons.search, l10n.search),
      ].indexed)
        _NavItem(
          icon: icon,
          label: label,
          selected: shell.currentIndex == i,
          // Tapping the current tab goes back to its start.
          onTap: () =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
        ),
    ];

    if (!landscape) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: context.blob.paper,
            border: Border(top: BorderSide(color: context.blob.divider)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              4,
              6,
              4,
              6 + MediaQuery.paddingOf(context).bottom,
            ),
            child: _Tabs(index: shell.currentIndex, items: items),
          ),
        ),
      );
    }

    return BlocSelector<AppSettingsCubit, AppSettingsState, NavRailSide>(
      selector: (s) => s.navRailSide,
      builder: (context, side) {
        final left = side == NavRailSide.left;
        final pad = MediaQuery.paddingOf(context);
        final rail = Container(
          width: 92 + (left ? pad.left : pad.right),
          padding: EdgeInsets.only(
            left: left ? pad.left : 0,
            right: left ? 0 : pad.right,
            top: pad.top,
            bottom: pad.bottom,
          ),
          decoration: BoxDecoration(
            border: Border(
              left: left
                  ? BorderSide.none
                  : BorderSide(color: context.blob.divider),
              right: left
                  ? BorderSide(color: context.blob.divider)
                  : BorderSide.none,
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: _Tabs(
                index: shell.currentIndex,
                items: items,
                vertical: true,
              ),
            ),
          ),
        );
        return Scaffold(
          body: Row(
            // "Left" means left, in either reading direction.
            textDirection: TextDirection.ltr,
            children: [
              if (left) rail,
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: left,
                  removeRight: !left,
                  child: shell,
                ),
              ),
              if (!left) rail,
            ],
          ),
        );
      },
    );
  }
}

/// The tabs, with one drop that pours to the current one. The gradient spans
/// the bar, so the drop changes colour on its way.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.index,
    required this.items,
    this.vertical = false,
  });

  static const _blob = Size(54, 34);
  static const _rowHeight = 68.0;

  final int index;
  final List<Widget> items;
  final bool vertical;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final slot = vertical
          ? Size(box.maxWidth, _rowHeight)
          : Size(box.maxWidth / items.length, _rowHeight);
      final size = vertical
          ? Size(box.maxWidth, _rowHeight * items.length)
          : Size(box.maxWidth, _rowHeight);
      final at = !vertical && rtl ? items.length - 1 - index : index;
      final center = vertical
          ? Offset(slot.width / 2, (at + .5) * _rowHeight)
          : Offset((at + .5) * slot.width, 0);
      return SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: LiquidMarker(
                size: size,
                target: Rect.fromLTWH(
                  center.dx - _blob.width / 2,
                  (vertical ? at * _rowHeight : 0) + 4,
                  _blob.width,
                  _blob.height,
                ),
              ),
            ),
            Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              children: [
                for (final i in items) SizedBox.fromSize(size: slot, child: i),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  /// Null shows the logo's smiling sticker, in its own colours.
  final SvgGenImage? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.blob;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkResponse(
          onTap: onTap,
          radius: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 34,
                  child: Center(
                    child: icon == null
                        ? Assets.images.face.image(
                            width: 28,
                            height: 28,
                            excludeFromSemantics: true,
                          )
                        : AppIcon(
                            icon!,
                            color: selected
                                ? BlobTokens.onGradient
                                : t.secondary,
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.25),
                  style: context.text.labelSmall!.copyWith(
                    color: selected ? t.ink : t.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
