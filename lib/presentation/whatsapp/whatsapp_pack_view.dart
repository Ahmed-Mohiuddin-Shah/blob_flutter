import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/local/app_database.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_pack_cubit.dart';
import 'package:blob_flutter/presentation/whatsapp/clip_trimmer.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:blob_flutter/services/whatsapp_pack_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Turns one collection into a WhatsApp pack, or updates the pack it has.
class WhatsappPackView extends StatelessWidget {
  const WhatsappPackView({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => WhatsappPackCubit(slug, appDatabase)..load(),
    child: BlocConsumer<WhatsappPackCubit, WhatsappPackState>(
      listenWhen: (a, b) => a.phase != b.phase,
      listener: (context, state) {
        if (state.phase == PackPhase.added) {
          return context.toast(context.l10n.whatsappAdded);
        }
        switch (state.problem) {
          case PackProblem.notInstalled:
            context.toastProblem(context.l10n.whatsappMissing);
          case PackProblem.refused:
            context.toastProblem(context.l10n.whatsappFailed);
          case PackProblem.stickers:
            if (state.failed == 0) context.toastError(state.error);
          case PackProblem.load || null:
        }
      },
      builder: (context, state) {
        final l10n = context.l10n;
        final cubit = context.read<WhatsappPackCubit>();
        final c = state.collection;
        final enough = state.items.length >= WhatsappPackBuilder.minStickers;
        return ZuneScaffold(
          title: l10n.whatsappPack.toLowerCase(),
          bottom: c == null || !enough ? null : _SendBar(state: state),
          slivers: [
            if (c == null)
              SliverToBoxAdapter(
                child: state.phase == PackPhase.loading
                    ? const Padding(
                        padding: EdgeInsets.all(Gap.xl),
                        child: Center(child: BlobSpinner()),
                      )
                    : MessageView.error(
                        context,
                        state.error,
                        onRetry: cubit.load,
                      ),
              )
            else if (!enough)
              SliverToBoxAdapter(child: _TooFew(state: state))
            else if (state.busy)
              SliverToBoxAdapter(child: _Building(state: state))
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverList.list(
                  children: [
                    AppField(
                      label: l10n.name,
                      initialValue: state.name,
                      maxLength: WhatsappPackBuilder.maxNameLength,
                      onChanged: cubit.rename,
                    ),
                    const SizedBox(height: Gap.l),
                    if (state.items.length > WhatsappPackBuilder.maxStickers)
                      _Note(l10n.packHoldsThirty),
                    if (state.leftOut > 0)
                      _Note(l10n.printsLeftOut(state.leftOut)),
                    if (state.failed > 0)
                      _Note(l10n.stickersFailed(state.failed), problem: true),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverGrid.builder(
                  gridDelegate: blobGrid(context),
                  itemCount: state.items.length,
                  itemBuilder: (_, i) => _PackTile(item: state.items[i]),
                ),
              ),
              if (state.picked.any((i) => i.hasSound))
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.page,
                    Gap.l,
                    Gap.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      l10n.packSounds,
                      style: context.text.bodyMedium!.copyWith(
                        color: context.blob.secondary,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.problem = false});

  final String text;
  final bool problem;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.m),
    child: Semantics(
      liveRegion: problem,
      child: Text(
        text,
        style: context.text.bodyLarge!.copyWith(
          color: problem ? context.blob.danger : context.blob.secondary,
        ),
      ),
    ),
  );
}

class _TooFew extends StatelessWidget {
  const _TooFew({required this.state});

  final WhatsappPackState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final missing = WhatsappPackBuilder.minStickers - state.items.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MessageView(
          icon: Assets.svgs.lucide.layers,
          title: l10n.packNeedsMoreTitle(missing),
          body: state.collection!.isOwner
              ? l10n.packNeedsMoreOwnerBody
              : l10n.packNeedsMoreBody,
          action: l10n.browseStickers,
          onAction: () => context.go(RouteNames.stickers),
        ),
        if (state.leftOut > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            child: _Note(l10n.printsLeftOut(state.leftOut)),
          ),
      ],
    );
  }
}

/// Finished stickers fall into one growing blob.
class _Building extends StatelessWidget {
  const _Building({required this.state});

  final WhatsappPackState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final total = state.picked.length;
    final waiting = state.phase == PackPhase.waiting;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.l, Gap.page, Gap.xl),
      child: Column(
        children: [
          LiquidProgress(done: waiting ? total : state.done, total: total),
          const SizedBox(height: Gap.l),
          Semantics(
            liveRegion: true,
            child: Text(
              waiting
                  ? l10n.waitingForWhatsapp
                  : l10n.preparingStickers(state.done, total),
              textAlign: TextAlign.center,
              style: context.text.headlineMedium,
            ),
          ),
          if (!waiting && state.animated) ...[
            const SizedBox(height: 12),
            Text(
              l10n.packKeepsOpen,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge!.copyWith(
                color: context.blob.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SendBar extends StatelessWidget {
  const _SendBar({required this.state});

  final WhatsappPackState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = state.picked.length;
    final missing = WhatsappPackBuilder.minStickers - count;
    final named = state.name.trim().isNotEmpty;
    return BlobButton(
      label: missing > 0
          ? l10n.pickMore(missing)
          : !named
          ? l10n.stillNeeded(l10n.name)
          : state.failed > 0
          ? l10n.tryAgain
          : state.sent == null
          ? l10n.addToWhatsapp(count)
          : state.isUpdate
          ? l10n.updateInWhatsapp
          : l10n.sendPackAgain,
      kind: BlobButtonKind.primary,
      expand: true,
      busy: state.busy,
      onPressed: missing > 0 || !named || state.phase == PackPhase.loading
          ? null
          : context.read<WhatsappPackCubit>().send,
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({required this.item});

  final PackItem item;

  Future<void> _trim(BuildContext context) async {
    final cubit = context.read<WhatsappPackCubit>();
    final choice = await showBlobSheet<ClipChoice>(
      context,
      title: context.l10n.trimTitle,
      builder: (_) => ClipTrimmer(item: item),
    );
    if (choice != null) {
      cubit.trim(item, choice.clip, withSound: choice.withSound);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = item.sticker;
    final cubit = context.read<WhatsappPackCubit>();
    // Unknown until the clip is opened.
    final length =
        item.length ?? (item.duration == null ? null : item.clip.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressBuilder(
          label: s.title,
          selected: item.picked,
          onTap: () {
            if (!cubit.toggle(item)) {
              context.toastProblem(
                l10n.pickLimit(WhatsappPackBuilder.maxStickers),
              );
            }
          },
          builder: (_, pressed) => StickerWell(
            id: s.id,
            imageUrl: s.thumbUrl,
            type: s.stickerType,
            hasAudio: item.hasSound,
            pressed: pressed,
            selected: item.picked,
          ),
        ),
        TileCaption(
          title: s.title,
          subtitle: item.failed
              ? l10n.stickerFailed
              : item.isClip && length != null
              ? l10n.clipSeconds(length.toStringAsFixed(1))
              : null,
          trailing: !item.isClip
              ? null
              : BlobIconButton(
                  icon: Assets.svgs.lucide.scissors,
                  label: l10n.trimNamed(s.title),
                  onPressed: () => _trim(context),
                ),
        ),
      ],
    );
  }
}
