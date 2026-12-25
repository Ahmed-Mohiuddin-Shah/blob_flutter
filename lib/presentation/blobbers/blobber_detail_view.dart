import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blobatar.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BlobberDetailView extends StatelessWidget {
  const BlobberDetailView({super.key, required this.idOrSlug});

  final String idOrSlug;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ItemCubit<BlobberModel>(() => BlobbersRepo.get(idOrSlug))..load(),
    child: BlocBuilder<ItemCubit<BlobberModel>, ItemState<BlobberModel>>(
      builder: (context, state) {
        final b = state.data;
        if (b != null) return _Profile(blobber: b);
        return ZuneScaffold(
          title: '',
          big: false,
          slivers: [
            SliverToBoxAdapter(
              child: state.loading
                  ? const _ProfileSkeleton()
                  : MessageView.error(
                      context,
                      state.error,
                      onRetry: context.read<ItemCubit<BlobberModel>>().load,
                    ),
            ),
          ],
        );
      },
    ),
  );
}

class _Profile extends StatefulWidget {
  const _Profile({required this.blobber});

  final BlobberModel blobber;

  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  late final _sections = [
    if (widget.blobber.profile.showStickers) SubjectType.sticker,
    if (widget.blobber.profile.showCollections) SubjectType.collection,
    if (widget.blobber.profile.showStickerSheets) SubjectType.sheet,
  ];
  late final _section = ValueNotifier(_sections.firstOrNull);
  late final _items = PagedCubit<LibraryItem>(_fetch);

  PageFetcher<LibraryItem> get _fetch {
    final section = _section.value!;
    return (c) => BlobbersRepo.library(widget.blobber.id, section, cursor: c);
  }

  @override
  void initState() {
    super.initState();
    if (_section.value != null) _items.load();
  }

  @override
  void dispose() {
    _section.dispose();
    if (_sections.isNotEmpty) _items.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.blobber;
    final l10n = context.l10n;
    return ZuneScaffold(
      title: b.displayTitle,
      big: false,
      onNearEnd: _sections.isEmpty ? null : _items.loadMore,
      actions: [
        BlobIconButton(
          icon: Assets.svgs.lucide.share2,
          label: l10n.shareLink,
          // The numeric link survives a change of name.
          onPressed: () =>
              LibraryActions.shareLink(context, RouteNames.blobberId(b.id)),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(child: _Head(blobber: b)),
        if (_sections.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.only(top: Gap.l, bottom: Gap.m),
            sliver: SliverToBoxAdapter(
              child: ValueListenableBuilder(
                valueListenable: _section,
                builder: (context, value, _) => PivotRow<SubjectType>(
                  value: value!,
                  onChanged: (v) {
                    _section.value = v;
                    _items.replace(_fetch);
                  },
                  choices: [
                    for (final s in _sections)
                      (
                        value: s,
                        label: switch (s) {
                          SubjectType.sticker => l10n.stickers,
                          SubjectType.collection => l10n.collections,
                          _ => l10n.sheets,
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          BlocBuilder<PagedCubit<LibraryItem>, PagedState<LibraryItem>>(
            bloc: _items,
            builder: (context, state) => PagedSliver(
              state: state,
              onRetry: _items.load,
              onMore: _items.loadMore,
              empty: MessageView(title: l10n.nothingHereYet),
              itemBuilder: (_, i) => LibraryTile(item: i),
            ),
          ),
        ],
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.blobber});

  final BlobberModel blobber;

  static SvgGenImage _icon(SocialLinkType type) => switch (type) {
    SocialLinkType.youtube => Assets.svgs.lucide.play,
    SocialLinkType.instagram => Assets.svgs.lucide.camera,
    SocialLinkType.internet => Assets.svgs.lucide.globe,
    SocialLinkType.merch => Assets.svgs.lucide.shoppingBag,
    SocialLinkType.other => Assets.svgs.lucide.link,
  };

  @override
  Widget build(BuildContext context) {
    final p = blobber.profile;
    final links = p.socialLinks.where((l) => l.url.isNotEmpty);
    final name = blobber.username ?? blobber.displayTitle;
    const banner = 148.0;
    const avatar = 132.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: banner + avatar / 2,
          child: Stack(
            children: [
              SizedBox(
                height: banner,
                width: double.infinity,
                child: p.bannerUrl == null
                    ? ColoredBox(color: context.blob.surfaceHigh)
                    : AppImage(p.bannerUrl, fit: BoxFit.cover),
              ),
              PositionedDirectional(
                start: Gap.page - 6,
                bottom: 0,
                // Paper around it, so it stands off the banner.
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: ShapeDecoration(
                    shape: BlobBorder.of(name),
                    color: context.blob.paper,
                  ),
                  child: Blobatar(
                    username: name,
                    imageUrl: p.avatarUrl,
                    size: avatar,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.m, Gap.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: NameText(
                  blobber.displayTitle,
                  style: context.text.displayMedium,
                ),
              ),
              if (p.description?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                NameText(p.description!, style: context.text.bodyLarge!),
              ],
              if (links.isNotEmpty) ...[
                const SizedBox(height: Gap.m),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final l in links)
                      BlobPill(
                        label: l.handle.isNotEmpty
                            ? l.handle
                            : Uri.tryParse(l.url)?.host ?? l.url,
                        leading: AppIcon(_icon(l.linkType), size: 18),
                        onTap: () => XUtils.launchURL(l.url),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(height: 148, shape: RoundedRectangleBorder()),
      Padding(
        padding: EdgeInsets.all(Gap.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 220, height: 40),
            SizedBox(height: Gap.m),
            Skeleton(height: 16),
          ],
        ),
      ),
    ],
  );
}
