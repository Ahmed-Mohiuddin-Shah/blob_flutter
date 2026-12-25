import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/prints/prints_repo.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/stickers/sticker_detail_view.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PrintDetailView extends StatelessWidget {
  const PrintDetailView({
    super.key,
    required this.kind,
    required this.idOrSlug,
  });

  final PrintKind kind;
  final String idOrSlug;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ItemCubit<PrintModel>(() => PrintsRepo.get(kind, idOrSlug))..load(),
    child: BlocBuilder<ItemCubit<PrintModel>, ItemState<PrintModel>>(
      builder: (context, state) {
        final cubit = context.read<ItemCubit<PrintModel>>();
        final p = state.data;
        final l10n = context.l10n;
        if (p == null) {
          return ZuneScaffold(
            title: (kind == PrintKind.sheet ? l10n.sheet : l10n.pack)
                .toLowerCase(),
            slivers: [
              SliverToBoxAdapter(
                child: state.loading
                    ? const Padding(
                        padding: EdgeInsets.all(Gap.page),
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Skeleton(),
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
        final paper = _Paper(print: p);
        final info = _PrintInfo(print: p);
        return ZuneScaffold(
          title: p.displayTitle,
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
                          Expanded(child: paper),
                          const SizedBox(width: Gap.xl),
                          Expanded(child: info),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          paper,
                          const SizedBox(height: Gap.l),
                          info,
                        ],
                      ),
              ),
            ),
            if (p.sheets.isNotEmpty) ...[
              SliverToBoxAdapter(child: SectionTitle(l10n.sheetsInPack)),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverGrid.builder(
                  gridDelegate: blobGrid(context, aspect: 3 / 4),
                  itemCount: p.sheets.length,
                  itemBuilder: (_, i) => PrintTile(print: p.sheets[i]),
                ),
              ),
            ],
            if (p.stickers.isNotEmpty) ...[
              SliverToBoxAdapter(child: SectionTitle(l10n.stickersOnSheet)),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverGrid.builder(
                  gridDelegate: blobGrid(context),
                  itemCount: p.stickers.length,
                  itemBuilder: (_, i) => LibraryTile(item: p.stickers[i]),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _Paper extends StatelessWidget {
  const _Paper({required this.print});

  final PrintModel print;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .6,
      ),
      child: Semantics(
        button: print.isReady,
        label: context.l10n.openFullSize,
        child: GestureDetector(
          onTap: !print.isReady
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => _FullSize(print: print),
                  ),
                ),
          child: PrintPaper(
            url: print.previewUrl,
            isPack: print.kind == PrintKind.pack,
            status: PrintTile.statusText(context, print),
          ),
        ),
      ),
    ),
  );
}

class _FullSize extends StatelessWidget {
  const _FullSize({required this.print});

  final PrintModel print;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 6,
            child: AppImage(print.mediaUrl('png'), label: print.displayTitle),
          ),
        ),
        PositionedDirectional(
          start: 8,
          top: MediaQuery.paddingOf(context).top + 6,
          child: BlobIconButton(
            filled: true,
            icon: Assets.svgs.lucide.x,
            label: context.l10n.close,
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    ),
  );
}

class _PrintInfo extends StatelessWidget {
  const _PrintInfo({required this.print});

  final PrintModel print;

  @override
  Widget build(BuildContext context) {
    final p = print;
    final l10n = context.l10n;
    final subject = (type: p.kind.subject, id: p.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: NameText(p.displayTitle, style: context.text.displayMedium),
        ),
        const SizedBox(height: 8),
        Text(
          [
            if (p.author != null) l10n.byAuthor(p.author!),
            PrintTile.countText(context, p),
          ].where((s) => s.isNotEmpty).join(' · '),
          style: context.text.titleMedium!.copyWith(
            color: context.blob.secondary,
          ),
        ),
        if (p.description?.isNotEmpty == true) ...[
          const SizedBox(height: Gap.m),
          Text(p.description!, style: context.text.bodyLarge),
        ],
        const SizedBox(height: Gap.l),
        if (!p.isReady)
          _NotReady(print: p)
        else ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _FileButton(
                print: p,
                format: 'pdf',
                kind: BlobButtonKind.primary,
              ),
              _FileButton(print: p, format: 'png', kind: BlobButtonKind.quiet),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              FavouriteButton(
                subject: subject,
                loaded: p.favourited,
                name: p.displayTitle,
                filled: true,
                size: 52,
              ),
              BlobIconButton(
                filled: true,
                size: 52,
                icon: Assets.svgs.lucide.folderPlus,
                label: l10n.addToCollection,
                onPressed: () =>
                    LibraryActions.addToCollection(context, subject),
              ),
              BlobIconButton(
                filled: true,
                size: 52,
                icon: Assets.svgs.lucide.share2,
                label: l10n.shareLink,
                onPressed: () => LibraryActions.shareLink(
                  context,
                  LibraryActions.path(p.kind.subject, p.slug ?? p.id),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FileButton extends StatelessWidget {
  const _FileButton({
    required this.print,
    required this.format,
    required this.kind,
  });

  final PrintModel print;
  final String format;
  final BlobButtonKind kind;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: BlocBuilder<SubmitCubit, SubmitState>(
      builder: (context, submit) => BlobButton(
        icon: Assets.svgs.lucide.download,
        label: format == 'pdf' ? context.l10n.getPdf : context.l10n.getPng,
        kind: kind,
        busy: submit.busy,
        onPressed: () => context.read<SubmitCubit>().submit(() async {
          await LibraryActions.sendFile(
            context,
            url: print.mediaUrl(format),
            name: print.displayTitle,
            extension: format,
          );
          return (data: null, error: null);
        }),
      ),
    ),
  );
}

class _NotReady extends StatelessWidget {
  const _NotReady({required this.print});

  final PrintModel print;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final me = context.select((MeCubit c) => c.state.me?.username);
    final cubit = context.read<ItemCubit<PrintModel>>();
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: BlocBuilder<SubmitCubit, SubmitState>(
        builder: (context, submit) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NoticeBox(
              icon: print.isFailed
                  ? Assets.svgs.lucide.circleAlert
                  : Assets.svgs.lucide.clock,
              color: print.isFailed ? context.blob.danger : null,
              title: print.isFailed ? l10n.printFailed : l10n.printPending,
              body: print.isFailed
                  ? print.errorMessage ?? l10n.printFailedBody
                  : l10n.printPendingBody,
            ),
            const SizedBox(height: Gap.m),
            if (!print.isFailed)
              BlobButton(
                kind: BlobButtonKind.quiet,
                icon: Assets.svgs.lucide.refreshCw,
                label: l10n.checkAgain,
                onPressed: cubit.load,
              )
            else if (me != null && me == print.username)
              BlobButton(
                icon: Assets.svgs.lucide.refreshCw,
                label: l10n.tryAgain,
                busy: submit.busy,
                onPressed: () async {
                  final r = await context.read<SubmitCubit>().submit(
                    () => PrintsRepo.retry(print.kind, print.id),
                  );
                  if (r?.error != null && context.mounted) {
                    context.toastError(r!.error);
                  }
                  await cubit.load();
                },
              ),
          ],
        ),
      ),
    );
  }
}
