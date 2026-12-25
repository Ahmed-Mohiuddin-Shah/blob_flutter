import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Empty, error and gate screens share one shape: headline, one line on what
/// to do, one button.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.title,
    this.body,
    this.icon,
    this.action,
    this.onAction,
    this.busy = false,
    this.primary = false,
    this.actions,
  });

  factory MessageView.error(
    BuildContext context,
    ApiError? error, {
    VoidCallback? onRetry,
  }) {
    final e = error ?? const ApiError();
    return MessageView(
      icon: e.kind == ApiErrorKind.offline
          ? Assets.svgs.lucide.wifiOff
          : Assets.svgs.lucide.circleAlert,
      title: switch (e.kind) {
        ApiErrorKind.offline => context.l10n.offlineTitle,
        ApiErrorKind.notFound => context.l10n.notFoundTitle,
        _ => context.l10n.errorTitle,
      },
      body: e.kind == ApiErrorKind.offline
          ? context.l10n.offlineBody
          : e.text(context.l10n),
      action: e.kind == ApiErrorKind.notFound
          ? context.l10n.browseStickers
          : context.l10n.tryAgain,
      onAction: e.kind == ApiErrorKind.notFound
          ? () => context.go(RouteNames.home)
          : onRetry,
    );
  }

  final String title;
  final String? body;
  final SvgGenImage? icon;
  final String? action;
  final VoidCallback? onAction;
  final bool busy;
  final bool primary;

  /// Instead of [action], when one button isn't enough.
  final Widget? actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Gap.page, Gap.l, Gap.page, Gap.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              shape: BlobBorder.of(title),
              color: context.blob.surface,
            ),
            child: AppIcon(icon!, size: 30),
          ),
          const SizedBox(height: Gap.l),
        ],
        Text(title, style: context.text.headlineLarge),
        if (body != null) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(
              body!,
              style: context.text.bodyLarge!.copyWith(
                color: context.blob.secondary,
              ),
            ),
          ),
        ],
        if (actions != null) ...[const SizedBox(height: Gap.l), actions!],
        if (action != null && (onAction != null || busy)) ...[
          const SizedBox(height: Gap.l),
          BlobButton(
            label: action!,
            busy: busy,
            kind: primary ? BlobButtonKind.primary : BlobButtonKind.solid,
            onPressed: onAction,
          ),
        ],
      ],
    ),
  );
}

/// Placeholder block that breathes while content loads.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.shape, this.width, this.height});

  final ShapeBorder? shape;
  final double? width;
  final double? height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: .45,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context)
        ? _controller.stop()
        : _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _controller,
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: ShapeDecoration(
        color: context.blob.surfaceHigh,
        shape:
            widget.shape ??
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
  );
}

SliverGridDelegate blobGrid(
  BuildContext context, {
  int? columns,
  double aspect = 1,
  int captionLines = 2,
}) {
  final cols = columns ?? context.gridColumns;
  final width = MediaQuery.sizeOf(context).width;
  final cell = (width - Gap.page * 2 - (cols - 1) * Gap.m) / cols;
  final scaler = MediaQuery.textScalerOf(context);
  double line(TextStyle style) => scaler.scale(style.fontSize!) * style.height!;
  final caption =
      16 +
      line(context.text.titleSmall!) +
      line(context.text.bodySmall!) * (captionLines - 1);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: cols,
    mainAxisSpacing: Gap.m,
    crossAxisSpacing: Gap.m,
    mainAxisExtent: cell / aspect + (captionLines == 0 ? 0 : caption),
  );
}

/// Every state of a paged list: skeleton, items, more, empty, error.
class PagedSliver<T> extends StatelessWidget {
  const PagedSliver({
    super.key,
    required this.state,
    required this.itemBuilder,
    required this.onRetry,
    required this.empty,
    this.onMore,
    this.columns,
    this.aspect = 1,
    this.captionLines = 2,
  }) : _list = false;

  const PagedSliver.list({
    super.key,
    required this.state,
    required this.itemBuilder,
    required this.onRetry,
    required this.empty,
    this.onMore,
  }) : _list = true,
       columns = 1,
       aspect = 1,
       captionLines = 0;

  final PagedState<T> state;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final VoidCallback onRetry;
  final VoidCallback? onMore;
  final Widget empty;
  final int? columns;
  final double aspect;
  final int captionLines;
  final bool _list;

  @override
  Widget build(BuildContext context) {
    final items = state.items;
    if (items.isEmpty && state.error != null) {
      return SliverToBoxAdapter(
        child: MessageView.error(context, state.error, onRetry: onRetry),
      );
    }
    if (state.isEmpty) return SliverToBoxAdapter(child: empty);

    final waiting = items.isEmpty;
    final count = waiting ? 8 : items.length;
    Widget cell(BuildContext context, int i) => waiting
        ? _list
              ? const _RowSkeleton()
              : _TileSkeleton(index: i, square: aspect == 1)
        : itemBuilder(context, items[i]);

    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: _list
              ? SliverList.separated(
                  itemCount: count,
                  itemBuilder: cell,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.l),
                )
              : SliverGrid.builder(
                  gridDelegate: blobGrid(
                    context,
                    columns: columns,
                    aspect: aspect,
                    captionLines: captionLines,
                  ),
                  itemCount: count,
                  itemBuilder: cell,
                ),
        ),
        if (state.loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(Gap.l),
              child: Center(child: BlobSpinner(size: 32)),
            ),
          )
        else if (state.error != null)
          SliverToBoxAdapter(
            child: InlineError(
              error: state.error!,
              onRetry: state.hasMore ? onMore ?? onRetry : onRetry,
            ),
          ),
      ],
    );
  }
}

class _TileSkeleton extends StatelessWidget {
  const _TileSkeleton({required this.index, required this.square});

  final int index;
  final bool square;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Skeleton(
            width: double.infinity,
            shape: square
                ? BlobBorder.of(index)
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Corner.media),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        const Skeleton(width: 96, height: 14),
        const SizedBox(height: 18),
      ],
    ),
  );
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Row(
      children: [
        Skeleton(width: 72, height: 72, shape: BlobBorder.a),
        SizedBox(width: Gap.m),
        Expanded(child: Skeleton(height: 18)),
        SizedBox(width: Gap.xl),
      ],
    ),
  );
}

/// An error next to content that still works.
class InlineError extends StatelessWidget {
  const InlineError({super.key, required this.error, this.onRetry});

  final ApiError error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Gap.page),
    child: Semantics(
      liveRegion: true,
      child: Row(
        children: [
          AppIcon(
            Assets.svgs.lucide.circleAlert,
            size: 20,
            color: context.blob.danger,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              error.text(context.l10n),
              style: context.text.bodyMedium!.copyWith(
                color: context.blob.danger,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: Text(context.l10n.tryAgain)),
        ],
      ),
    ),
  );
}
