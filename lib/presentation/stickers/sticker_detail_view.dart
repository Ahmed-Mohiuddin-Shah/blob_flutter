import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/categories/category_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/logic/stickers/sticker_detail_cubit.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/stickers/sticker_media_view.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class StickerDetailView extends StatelessWidget {
  const StickerDetailView({super.key, required this.idOrSlug, this.preview});

  final String idOrSlug;
  final StickerPreview? preview;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        StickerDetailCubit(idOrSlug, preview: preview?.sticker)..load(),
    child: BlocBuilder<StickerDetailCubit, StickerDetailState>(
      builder: (context, state) {
        final cubit = context.read<StickerDetailCubit>();
        final s = state.sticker;
        if (s == null) {
          return ZuneScaffold(
            title: context.l10n.sticker.toLowerCase(),
            slivers: [
              SliverToBoxAdapter(
                child: state.loading
                    ? const Padding(
                        padding: EdgeInsets.all(Gap.page),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Skeleton(shape: BlobBorder.a),
                        ),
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
        final wide = MediaQuery.sizeOf(context).width >= 720;
        final media = _HeroMedia(
          sticker: s,
          heroTag: preview?.heroTag ?? 'sticker-${s.id}',
        );
        final info = _StickerInfo(sticker: s, loading: state.loading);
        return ZuneScaffold(
          title: s.displayTitle,
          big: false,
          onRefresh: cubit.load,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              sliver: SliverToBoxAdapter(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: media),
                          const SizedBox(width: Gap.xl),
                          Expanded(child: info),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          media,
                          const SizedBox(height: Gap.l),
                          info,
                        ],
                      ),
              ),
            ),
            if (state.error != null)
              SliverToBoxAdapter(
                child: InlineError(error: state.error!, onRetry: cubit.load),
              ),
            if (state.related.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionTitle(
                  context.l10n.moreInCategory(_category(context, s)),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverGrid.builder(
                  gridDelegate: blobGrid(
                    context,
                    columns: context.gridColumns + 1,
                    captionLines: 0,
                  ),
                  itemCount: state.related.length,
                  itemBuilder: (_, i) => _RelatedSticker(state.related[i]),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Gap.page, Gap.xl, Gap.page, Gap.m),
    child: Semantics(
      header: true,
      child: Text(text, style: context.text.headlineMedium),
    ),
  );
}

class _RelatedSticker extends StatelessWidget {
  const _RelatedSticker(this.sticker);

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final tag = 'related-${sticker.id}';
    return PressBuilder(
      label: sticker.displayTitle,
      onTap: () => LibraryActions.openSticker(context, sticker, tag),
      onLongPress: () => LibraryActions.stickerMenu(context, sticker),
      builder: (_, pressed) => Hero(
        tag: tag,
        child: StickerWell(
          id: sticker.id,
          imageUrl: sticker.previewUrl,
          type: sticker.type,
          pressed: pressed,
        ),
      ),
    );
  }
}

class _HeroMedia extends StatelessWidget {
  const _HeroMedia({required this.sticker, required this.heroTag});

  final StickerModel sticker;
  final Object heroTag;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .62,
    ),
    child: Hero(
      tag: heroTag,
      // The card's picture flies; the player only exists at the end.
      // Its blob flows on the way, and is back in shape on landing.
      flightShuttleBuilder: (_, flight, _, _, _) => AnimatedBuilder(
        animation: flight,
        builder: (_, _) => StickerWell(
          id: sticker.id,
          imageUrl: sticker.previewUrl,
          pressed: flight.value > .05 && flight.value < .55,
        ),
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.all(box.maxWidth * .03),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: BlobBorder.of(sticker.id),
                    color: context.blob.surface,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(box.maxWidth * .07),
                child: StickerMediaView(
                  key: ValueKey(sticker.media.length),
                  sticker: sticker,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StickerInfo extends StatelessWidget {
  const _StickerInfo({required this.sticker, required this.loading});

  final StickerModel sticker;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final l10n = context.l10n;
    final status = stickerStatus(context, s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: NameText(s.displayTitle, style: context.text.displayMedium),
        ),
        if (s.author != null) ...[
          const SizedBox(height: 4),
          _Credit(sticker: s),
        ],
        _Likes(sticker: s),
        const SizedBox(height: Gap.l),
        _Actions(sticker: s, loading: loading),
        if (status != null) ...[
          const SizedBox(height: Gap.l),
          StatusBanner(sticker: s),
        ],
        _OwnerActions(sticker: s),
        if (s.description?.isNotEmpty == true) ...[
          const SizedBox(height: Gap.l),
          NameText(s.description!, style: context.text.bodyLarge!),
        ],
        if (s.tags.isNotEmpty || s.categorySlug != null) ...[
          const SizedBox(height: Gap.l),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (s.categorySlug != null)
                BlobPill(
                  label: _category(context, s),
                  onTap: () =>
                      context.push(RouteNames.browseCategory(s.categorySlug!)),
                ),
              for (final t in s.tags)
                BlobPill(
                  label: '#$t',
                  onTap: () => context.push(RouteNames.browseTag(t)),
                ),
            ],
          ),
        ],
        const SizedBox(height: Gap.m),
        ActionRow(
          icon: Assets.svgs.lucide.messageCircle,
          label: l10n.addToWhatsappPack,
          chevron: true,
          onTap: () => LibraryActions.addToWhatsappPack(context, s),
        ),
        if (s.remixedFromSlug != null)
          ActionRow(
            icon: Assets.svgs.lucide.shuffle,
            label: l10n.remixedFrom,
            detail: s.remixedFromTitle,
            chevron: true,
            onTap: () =>
                context.pushOrPopTo(RouteNames.sticker(s.remixedFromSlug!)),
          ),
        if (s.sourceUrl?.isNotEmpty == true)
          ActionRow(
            icon: Assets.svgs.lucide.link,
            label: l10n.originalSource,
            detail: Uri.tryParse(s.sourceUrl!)?.host,
            chevron: true,
            onTap: () => XUtils.launchURL(s.sourceUrl!),
          ),
        if (!loading && s.isPublic && s.moderationStatus == Moderation.approved)
          ActionRow(
            icon: Assets.svgs.lucide.flag,
            label: l10n.creditWrong,
            detail: l10n.creditWrongBody,
            chevron: true,
            onTap: () => context.push(RouteNames.claim(s.id), extra: s),
          ),
      ],
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit({required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final open = s.blobberSlug ?? s.blobberId;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        link: open != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: open == null
              ? null
              : () => context.pushOrPopTo(
                  s.blobberId != null
                      ? RouteNames.blobberId(s.blobberId!)
                      : RouteNames.blobber(open),
                ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: 1,
              child: Text(
                context.l10n.byAuthor(s.author!),
                style: context.text.titleMedium!.copyWith(
                  color: open == null
                      ? context.blob.secondary
                      : context.blob.pinkText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.sticker, required this.loading});

  final StickerModel sticker;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final l10n = context.l10n;
    final icons = Assets.svgs.lucide;
    final subject = (type: SubjectType.sticker, id: s.id);
    final canRemix = context.select((MeCubit c) => c.state.can.canUpload);
    // Send fills whatever the round buttons leave, or a line of its own when
    // that is too little for its label.
    final send = BlocProvider(
      create: (_) => SubmitCubit(),
      child: BlocBuilder<SubmitCubit, SubmitState>(
        builder: (context, submit) => BlobButton(
          icon: icons.send,
          label: l10n.send,
          expand: true,
          kind: BlobButtonKind.primary,
          busy: submit.busy,
          onPressed: loading
              ? null
              : () => context.read<SubmitCubit>().submit(() async {
                  await LibraryActions.sendSticker(context, s);
                  return (data: null, error: null);
                }),
        ),
      ),
    );
    final others = [
      FavouriteButton(
        subject: subject,
        loaded: s.favourited,
        name: s.displayTitle,
        filled: true,
        size: 52,
      ),
      BlobIconButton(
        filled: true,
        size: 52,
        icon: icons.folderPlus,
        label: l10n.addToCollection,
        onPressed: () => LibraryActions.addToCollection(context, subject),
      ),
      if (canRemix)
        BlobIconButton(
          filled: true,
          size: 52,
          icon: icons.shuffle,
          label: l10n.remix,
          onPressed: () =>
              context.pushOrPopTo(RouteNames.remix(s.slug ?? s.id)),
        ),
      BlobIconButton(
        filled: true,
        size: 52,
        icon: icons.link,
        label: l10n.shareLink,
        onPressed: () => LibraryActions.shareLink(
          context,
          RouteNames.sticker(s.slug ?? s.id),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final left = box.maxWidth - others.length * (52 + 8);
        final oneLine = left >= 120 * MediaQuery.textScalerOf(context).scale(1);
        final row = Row(
          spacing: 8,
          children: [
            if (oneLine) Expanded(child: send),
            ...others,
          ],
        );
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: oneLine ? row : Column(spacing: 10, children: [send, row]),
        );
      },
    );
  }
}

class _OwnerActions extends StatelessWidget {
  const _OwnerActions({required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final s = sticker;
    final me = context.select((MeCubit c) => c.state.me);
    // Older servers don't send canEdit; then the uploader is the editor.
    final canEdit =
        s.canEdit ?? (me?.username != null && me!.username == s.username);
    if (!canEdit) return const SizedBox.shrink();
    final key = s.slug ?? s.id;
    Future<void> openAndReload(String route) async {
      final cubit = context.read<StickerDetailCubit>();
      await context.push(route);
      await cubit.load();
    }

    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          BlobButton(
            kind: BlobButtonKind.quiet,
            icon: Assets.svgs.lucide.pencil,
            label: context.l10n.editDetails,
            onPressed: () => openAndReload(RouteNames.edit(key)),
          ),
          if (s.isComposable)
            BlobButton(
              kind: BlobButtonKind.quiet,
              icon: Assets.svgs.lucide.image,
              label: context.l10n.editPicture,
              onPressed: () => openAndReload(RouteNames.compose(key)),
            ),
        ],
      ),
    );
  }
}

String _category(BuildContext context, StickerModel s) =>
    CategoryModel.labelOf(context.l10n, s.categorySlug, s.categoryName);

class _Likes extends StatelessWidget {
  const _Likes({required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final subject = (type: SubjectType.sticker, id: sticker.id);
    final likes = context.select(
      (LibraryCubit c) => c.state.likes[subject] ?? sticker.likesCount ?? 0,
    );
    if (likes == 0) return const SizedBox.shrink();
    return Text(
      context.l10n.likesCount(likes),
      style: context.text.bodyMedium!.copyWith(color: context.blob.secondary),
    );
  }
}
