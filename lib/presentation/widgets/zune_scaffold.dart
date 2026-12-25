import 'dart:math' as math;
import 'dart:ui';

import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blobatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Page frame. The title starts huge, runs off the trailing edge if it is long,
/// and shrinks into the bar as the page scrolls.
class ZuneScaffold extends StatelessWidget {
  const ZuneScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.actions = const [],
    this.isTab = false,
    this.big = true,
    this.fab,
    this.bottom,
    this.onRefresh,
    this.onNearEnd,
    this.onBack,
  });

  final String title;
  final List<Widget> slivers;
  final List<Widget> actions;

  /// Tab roots show the logo and the account instead of a back button.
  final bool isTab;

  /// False for pages whose content brings its own headline: the title then
  /// only appears in the bar, once scrolled.
  final bool big;
  final Widget? fab;

  /// Stays above the keyboard and the system bar.
  final Widget? bottom;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onNearEnd;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    Widget body = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _ZuneHeader(
            title: title,
            isTab: isTab,
            big: big,
            actions: actions,
            onBack: onBack,
            top: MediaQuery.paddingOf(context).top,
            style: context.text.displayLarge!,
            scaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.35),
          ),
        ),
        ...slivers,
        SliverToBoxAdapter(
          child: SizedBox(
            height:
                (bottom == null ? MediaQuery.paddingOf(context).bottom : 0) +
                (fab == null ? Gap.l : 104),
          ),
        ),
      ],
    );
    if (onRefresh != null) {
      body = LiquidRefresh(onRefresh: onRefresh!, child: body);
    }
    if (onNearEnd != null) {
      body = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0 && n.metrics.extentAfter < 900) onNearEnd!();
          return false;
        },
        child: body,
      );
    }
    return Scaffold(
      floatingActionButton: fab,
      bottomNavigationBar: bottom == null ? null : _BottomBar(child: bottom!),
      body: body,
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.blob.paper,
        border: Border(top: BorderSide(color: context.blob.divider)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Gap.page,
          12,
          Gap.page,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: child,
      ),
    ),
  );
}

class _ZuneHeader extends SliverPersistentHeaderDelegate {
  _ZuneHeader({
    required this.title,
    required this.isTab,
    required this.big,
    required this.actions,
    required this.onBack,
    required this.top,
    required this.style,
    required this.scaler,
  });

  static const bar = 60.0;
  static const _small = 22.0;

  final String title;
  final bool isTab;
  final bool big;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final double top;
  final TextStyle style;
  final TextScaler scaler;

  double get _bigSize => scaler.scale(style.fontSize!);
  double get _lineHeight => _bigSize * style.height!;

  @override
  double get minExtent => top + bar;

  @override
  double get maxExtent => minExtent + (big ? _lineHeight + 24 : 0);

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final t = context.blob;
    final range = maxExtent - minExtent;
    final p = big ? (shrink / range).clamp(0.0, 1.0) : (overlaps ? 1.0 : 0.0);
    final width = MediaQuery.sizeOf(context).width;

    final smallScale = _small * math.min(scaler.scale(10) / 10, 1.2) / _bigSize;
    final scale = lerpDouble(1, smallScale, p)!;
    // Leaves room for the back button on one side and actions on the other.
    final startSmall = isTab ? 82.0 : 64.0;
    final start = lerpDouble(Gap.page, startSmall, p)!;
    final endRoom = 12.0 + 52 * (actions.length + (isTab ? 1 : 0));
    final y = lerpDouble(
      top + bar,
      top + (bar - _lineHeight * smallScale) / 2,
      p,
    )!;

    Widget heading = Text(
      title,
      maxLines: 1,
      softWrap: false,
      overflow: p > .6 ? TextOverflow.ellipsis : TextOverflow.visible,
      textScaler: scaler,
      style: style,
    );
    heading = PositionedDirectional(
      start: start,
      top: big ? y : top + (bar - _lineHeight * smallScale) / 2,
      width: p > .6 ? (width - start - endRoom) / scale : width * 3,
      height: _lineHeight,
      child: Semantics(
        header: true,
        child: Transform.scale(
          scale: scale,
          alignment: AlignmentDirectional.topStart.resolve(
            Directionality.of(context),
          ),
          child: heading,
        ),
      ),
    );

    return Material(
      color: t.paper,
      child: ClipRect(
        child: Stack(
          children: [
            if (big)
              heading
            else
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: p,
                  duration: Motion.of(context, Motion.fast),
                  child: Stack(children: [heading]),
                ),
              ),
            PositionedDirectional(
              top: top,
              start: 8,
              end: 12,
              height: bar,
              child: Row(
                children: [
                  if (isTab)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 8),
                      child: BlobMark(),
                    )
                  else
                    BlobIconButton(
                      icon: Assets.svgs.lucide.arrowLeft,
                      label: context.l10n.back,
                      onPressed:
                          onBack ??
                          () async {
                            // Unlike pop, this lets a page ask first.
                            final handled = await Navigator.maybePop(context);
                            if (!handled && context.mounted) {
                              XUtils.safePop(context);
                            }
                          },
                    ),
                  const Spacer(),
                  for (final a in actions) ...[a, const SizedBox(width: 4)],
                  if (isTab) const AccountButton(),
                ],
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: Opacity(opacity: p == 1 ? 1 : 0, child: const Divider()),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_ZuneHeader old) => true;
}

/// The BLOB logo, [width] wide.
class BlobMark extends StatelessWidget {
  const BlobMark({super.key, this.width = 56});

  final double width;

  @override
  Widget build(BuildContext context) => Assets.images.logo.image(
    width: width,
    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
  );
}

class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select((AuthCubit c) => c.state.isSignedIn);
    final username = context.select((MeCubit c) => c.state.me?.username ?? '');
    if (!signedIn) {
      return BlobIconButton(
        icon: Assets.svgs.lucide.user,
        label: context.l10n.signIn,
        filled: true,
        onPressed: () => context.pushOrPopTo(RouteNames.profile),
      );
    }
    return Tooltip(
      message: context.l10n.profile,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: context.l10n.profile,
        excludeSemantics: true,
        child: InkResponse(
          radius: 28,
          onTap: () => context.pushOrPopTo(RouteNames.profile),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Blobatar(username: username, size: 40),
          ),
        ),
      ),
    );
  }
}
