import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/logic/collections/collection_detail_cubit.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CollectionDetailView extends StatelessWidget {
  const CollectionDetailView({super.key, required this.slug});

  final String slug;

  static Future<void> _remove(
    BuildContext context,
    CollectionDetailCubit cubit,
    LibraryItem item,
  ) async {
    final error = await cubit.remove(item);
    if (!context.mounted) return;
    if (error != null) return context.toastError(error);
    context.toast(
      context.l10n.removedNamed(item.title),
      action: context.l10n.undo,
      onAction: () async {
        final error = await cubit.putBack(item);
        if (error != null && context.mounted) context.toastError(error);
      },
    );
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => CollectionDetailCubit(slug)..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: BlocBuilder<CollectionDetailCubit, ItemState<CollectionModel>>(
      builder: (context, state) {
        final cubit = context.read<CollectionDetailCubit>();
        final c = state.data;
        final l10n = context.l10n;
        if (c == null) {
          return ZuneScaffold(
            title: l10n.collection.toLowerCase(),
            slivers: [
              SliverToBoxAdapter(
                child: state.loading
                    ? const Padding(
                        padding: EdgeInsets.all(Gap.xl),
                        child: Center(child: BlobSpinner()),
                      )
                    : MessageView.error(
                        context,
                        state.error,
                        onRetry: cubit.load,
                      ),
              ),
            ],
          );
        }
        return ZuneScaffold(
          title: c.displayTitle,
          big: false,
          onRefresh: cubit.load,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.l),
              sliver: SliverToBoxAdapter(child: _Intro(collection: c)),
            ),
            if (state.error != null)
              SliverToBoxAdapter(
                child: InlineError(error: state.error!, onRetry: cubit.load),
              ),
            if (c.items.isEmpty)
              SliverToBoxAdapter(
                child: MessageView(
                  title: l10n.emptyCollectionTitle,
                  body: c.isOwner
                      ? l10n.emptyCollectionOwnerBody
                      : l10n.emptyCollectionBody,
                  action: c.isOwner ? l10n.browseStickers : null,
                  onAction: () => context.go(RouteNames.stickers),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverGrid.builder(
                  gridDelegate: blobGrid(context),
                  itemCount: c.items.length,
                  itemBuilder: (_, i) => LibraryTile(
                    item: c.items[i],
                    onRemove: !c.isOwner
                        ? null
                        : () => _remove(context, cubit, c.items[i]),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Intro extends StatelessWidget {
  const _Intro({required this.collection});

  final CollectionModel collection;

  Future<void> _makePack(BuildContext context) async {
    final r = await context.read<SubmitCubit>().submit(
      () => CollectionsRepo.makePack(collection.slug!),
    );
    if (r == null || !context.mounted) return;
    if (r.error != null) return context.toastError(r.error);
    context.push(RouteNames.pack(r.data!.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = collection;
    final l10n = context.l10n;
    final sheets = c.items.where((i) => i.type == SubjectType.sheet).length;
    final canUpload = context.select((MeCubit m) => m.state.can.canUpload);
    final busy = context.watch<SubmitCubit>().state.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: NameText(c.displayTitle, style: context.text.displayMedium),
        ),
        const SizedBox(height: 8),
        Text(
          [
            if (c.author != null) l10n.byAuthor(c.author!),
            l10n.itemCount(c.items.length),
          ].join(' · '),
          style: context.text.titleMedium!.copyWith(
            color: context.blob.secondary,
          ),
        ),
        if (c.description?.isNotEmpty == true) ...[
          const SizedBox(height: Gap.m),
          NameText(c.description!, style: context.text.bodyLarge!),
        ],
        if (c.tags.isNotEmpty) ...[
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in c.tags)
                BlobPill(
                  label: '#$t',
                  onTap: () => context.push(RouteNames.browseTag(t)),
                ),
            ],
          ),
        ],
        const SizedBox(height: Gap.l),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FavouriteButton(
              subject: (type: SubjectType.collection, id: c.id),
              loaded: c.favourited,
              name: c.displayTitle,
              size: 52,
              filled: true,
            ),
            BlobIconButton(
              filled: true,
              size: 52,
              icon: Assets.svgs.lucide.share2,
              label: l10n.shareLink,
              onPressed: () => LibraryActions.shareLink(
                context,
                RouteNames.collection(c.slug ?? c.id),
              ),
            ),
            if (c.items.any((i) => i.type == SubjectType.sticker))
              BlobButton(
                kind: BlobButtonKind.quiet,
                icon: Assets.svgs.lucide.messageCircle,
                label: l10n.whatsappPack,
                onPressed: () =>
                    context.push(RouteNames.whatsappPack(c.slug ?? c.id)),
              ),
            if (c.isOwner)
              BlobButton(
                kind: BlobButtonKind.quiet,
                icon: Assets.svgs.lucide.pencil,
                label: l10n.edit,
                onPressed: () async {
                  final cubit = context.read<CollectionDetailCubit>();
                  await context.push(
                    RouteNames.editCollection(c.slug!),
                    extra: c,
                  );
                  await cubit.load();
                },
              ),
            if (c.isOwner && canUpload && sheets >= PrintModel.minPackSheets)
              BlobButton(
                kind: BlobButtonKind.quiet,
                icon: Assets.svgs.lucide.package,
                label: l10n.makePack,
                busy: busy,
                onPressed: () => _makePack(context),
              ),
          ],
        ),
      ],
    );
  }
}
