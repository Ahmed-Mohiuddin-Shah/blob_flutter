import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/stickers/stickers_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_fab.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StickersView extends StatelessWidget {
  const StickersView({super.key, this.category, this.isTab = true});

  /// Category slug.
  final String? category;

  /// False when opened from a sticker, so Back returns to it.
  final bool isTab;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      context.read<LibraryCubit>().loadCategories();
      final cubit = StickersCubit();
      category == null ? cubit.load() : cubit.showCategory(category);
      return cubit;
    },
    child: _StickersBody(initialCategory: category, isTab: isTab),
  );
}

class _StickersBody extends StatefulWidget {
  const _StickersBody({this.initialCategory, required this.isTab});

  final bool isTab;

  final String? initialCategory;

  @override
  State<_StickersBody> createState() => _StickersBodyState();
}

class _StickersBodyState extends State<_StickersBody> {
  late final _category = ValueNotifier(widget.initialCategory);

  @override
  void dispose() {
    _category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StickersCubit>();
    final l10n = context.l10n;
    return ZuneScaffold(
      title: l10n.stickers.toLowerCase(),
      isTab: widget.isTab,
      onRefresh: cubit.load,
      onNearEnd: cubit.loadMore,
      fab: !widget.isTab
          ? null
          : BlobFab(
              icon: Assets.svgs.lucide.upload,
              label: l10n.uploadSticker,
              onTap: () => context.pushOrPopTo(RouteNames.upload),
            ),
      slivers: [
        SliverToBoxAdapter(
          child:
              BlocSelector<LibraryCubit, LibraryState, List<Choice<String?>>>(
                selector: (s) => [
                  (value: null, label: l10n.all),
                  for (final c in s.categories)
                    (value: c.slug, label: c.label(l10n)),
                ],
                builder: (context, choices) => ValueListenableBuilder(
                  valueListenable: _category,
                  builder: (context, value, _) => PillRow<String?>(
                    choices: choices,
                    value: value,
                    onChanged: (slug) {
                      _category.value = slug;
                      cubit.showCategory(slug);
                    },
                  ),
                ),
              ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Gap.m)),
        BlocBuilder<StickersCubit, PagedState<StickerModel>>(
          builder: (context, state) => PagedSliver(
            state: state,
            onRetry: cubit.load,
            onMore: cubit.loadMore,
            empty: MessageView(
              title: l10n.noStickersTitle,
              body: l10n.noStickersInCategory,
            ),
            itemBuilder: (_, s) => StickerTile(sticker: s),
          ),
        ),
      ],
    );
  }
}
