import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/me/me_model.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/blobatar.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The user, and everything that is theirs.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = BlobIconButton(
      icon: Assets.svgs.lucide.settings,
      label: l10n.settings,
      onPressed: () => context.push(RouteNames.settings),
    );
    return AuthGate(
      title: l10n.profile,
      actions: [settings],
      child: BlocBuilder<MeCubit, MeState>(
        builder: (context, state) {
          final me = state.me;
          final icons = Assets.svgs.lucide;
          Widget go(SvgGenImage icon, String label, String route) => ActionRow(
            icon: icon,
            label: label,
            chevron: true,
            onTap: () => context.push(route),
          );
          return ZuneScaffold(
            title: l10n.profile.toLowerCase(),
            actions: [settings],
            onRefresh: context.read<MeCubit>().load,
            slivers: [
              if (me == null)
                SliverToBoxAdapter(
                  child: state.error != null
                      ? InlineError(
                          error: state.error!,
                          onRetry: context.read<MeCubit>().load,
                        )
                      : const _HeadSkeleton(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Head(me: me),
                        const SizedBox(height: Gap.l),
                        if (!state.can.isActive)
                          NoticeBox(
                            icon: icons.clock,
                            title: l10n.inactiveTitle,
                            body: l10n.inactiveBody,
                          )
                        else if (state.can.canUpload)
                          BlobButton(
                            label: l10n.uploadSticker,
                            icon: icons.upload,
                            kind: BlobButtonKind.primary,
                            onPressed: () => context.push(RouteNames.upload),
                          )
                        else
                          NoticeBox(
                            icon: icons.upload,
                            title: l10n.membersOnlyTitle,
                            body: l10n.membersOnlyBody,
                          ),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.page,
                  Gap.l,
                  Gap.page,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    go(icons.stickyNote, l10n.uploads, RouteNames.uploads),
                    go(
                      icons.circleAlert,
                      l10n.statusNeedsEdit,
                      RouteNames.uploadsWith(Moderation.needsEdit),
                    ),
                    go(icons.heart, l10n.favourites, RouteNames.favourites),
                    go(icons.printer, l10n.myPrints, RouteNames.profilePrints),
                    go(icons.user, l10n.myBlobber, RouteNames.profileBlobber),
                    go(
                      icons.messageCircle,
                      l10n.whatsappPacks,
                      RouteNames.whatsappPacks,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.me});

  final MeModel me;

  @override
  Widget build(BuildContext context) {
    final avatar = Blobatar(username: me.username ?? '', size: 112);
    final names = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NameText(me.displayTitle, style: context.text.headlineLarge),
        if (me.username != null)
          NameText(
            '@${me.username}',
            style: context.text.bodyLarge!.copyWith(
              color: context.blob.secondary,
            ),
          ),
      ],
    );
    // Beside the picture, large text would break in the middle of a name.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          avatar,
          const SizedBox(height: Gap.m),
          names,
        ],
      );
    }
    return Row(
      children: [
        avatar,
        const SizedBox(width: Gap.l),
        Expanded(child: names),
      ],
    );
  }
}

class _HeadSkeleton extends StatelessWidget {
  const _HeadSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: Gap.page),
    child: Row(
      children: [
        Skeleton(width: 112, height: 112, shape: CircleBorder()),
        SizedBox(width: Gap.l),
        Expanded(child: Skeleton(height: 36)),
      ],
    ),
  );
}
