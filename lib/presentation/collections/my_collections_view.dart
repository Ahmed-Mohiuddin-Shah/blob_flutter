import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/local/app_database.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_packs_cubit.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_sender.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The member's collections, each of which can be a WhatsApp pack.
class WhatsappPacksView extends StatelessWidget {
  const WhatsappPacksView({super.key});

  static Future<void> _open(BuildContext context, String slug) async {
    final cubit = context.read<WhatsappPacksCubit>();
    await context.push(RouteNames.whatsappPack(slug));
    await cubit.load();
  }

  static Future<void> _sendAgain(
    BuildContext context,
    WhatsappPackDraft pack,
  ) async {
    final answer = await context.read<WhatsappPacksCubit>().sendAgain(pack);
    if (!context.mounted) return;
    switch (answer) {
      case SendAnswer.added:
        context.toast(context.l10n.whatsappAdded);
      case SendAnswer.notInstalled:
        context.toastProblem(context.l10n.whatsappMissing);
      case SendAnswer.refused:
        context.toastProblem(context.l10n.whatsappFailed);
      case SendAnswer.cancelled:
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthGate(
      title: l10n.whatsappPacks,
      child: BlocProvider(
        create: (_) => WhatsappPacksCubit(appDatabase)..load(),
        child: BlocBuilder<WhatsappPacksCubit, WhatsappPacksState>(
          builder: (context, state) {
            final cubit = context.read<WhatsappPacksCubit>();
            final others = state.others;
            return ZuneScaffold(
              title: l10n.whatsappPacks.toLowerCase(),
              onRefresh: cubit.load,
              slivers: [
                if (state.collections.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.page,
                      0,
                      Gap.page,
                      Gap.l,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        l10n.whatsappPacksBody,
                        style: context.text.bodyLarge!.copyWith(
                          color: context.blob.secondary,
                        ),
                      ),
                    ),
                  ),
                if (state.error != null)
                  SliverToBoxAdapter(
                    child: InlineError(
                      error: state.error!,
                      onRetry: cubit.load,
                    ),
                  ),
                if (state.loading && state.collections.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(Gap.xl),
                      child: Center(child: BlobSpinner()),
                    ),
                  )
                else if (state.collections.isEmpty && state.error == null)
                  SliverToBoxAdapter(
                    child: MessageView(
                      title: l10n.noPackCollectionsTitle,
                      body: l10n.noPackCollectionsBody,
                      action: l10n.browseStickers,
                      onAction: () => context.go(RouteNames.stickers),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                    sliver: SliverGrid.builder(
                      gridDelegate: blobGrid(context),
                      itemCount: state.collections.length,
                      itemBuilder: (context, i) {
                        final c = state.collections[i];
                        final sent = state.isSent(c);
                        final detail = sent
                            ? l10n.inWhatsapp
                            : l10n.itemCount(c.itemCount);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PressBuilder(
                              label: '${c.displayTitle}, $detail',
                              onTap: () => _open(context, c.slug ?? c.id),
                              builder: (_, pressed) => CollectionCollage(
                                id: c.id,
                                urls: c.previewUrls,
                                pressed: pressed,
                              ),
                            ),
                            TileCaption(
                              title: c.displayTitle,
                              subtitle: detail,
                              trailing: !sent
                                  ? null
                                  : Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: AppIcon(
                                        Assets.svgs.lucide.check,
                                        color: context.blob.success,
                                      ),
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                if (others.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.page,
                      Gap.l,
                      Gap.page,
                      0,
                    ),
                    sliver: SliverList.list(
                      children: [
                        Text(
                          l10n.earlierPacks,
                          style: context.text.headlineMedium,
                        ),
                        for (final p in others)
                          ActionRow(
                            icon: Assets.svgs.lucide.messageCircle,
                            label: p.name,
                            detail: p.collectionSlug == null
                                ? l10n.sendPackAgain
                                : l10n.inWhatsapp,
                            chevron: p.collectionSlug != null,
                            onTap: () => p.collectionSlug == null
                                ? _sendAgain(context, p)
                                : _open(context, p.collectionSlug!),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
