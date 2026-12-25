import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_fab.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The user's own stickers in every review state.
class UploadsView extends StatelessWidget {
  const UploadsView({super.key, this.status});

  /// One of [Moderation], or everything.
  final String? status;

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.uploads,
    child: BlocProvider(
      create: (_) => PagedCubit<StickerModel>(_fetch(status))..load(),
      child: _Uploads(status: status),
    ),
  );

  static PageFetcher<StickerModel> _fetch(String? status) =>
      (c) => StickersRepo.list(mine: true, status: status, cursor: c);
}

class _Uploads extends StatefulWidget {
  const _Uploads({this.status});

  final String? status;

  @override
  State<_Uploads> createState() => _UploadsState();
}

class _UploadsState extends State<_Uploads> {
  late final _status = ValueNotifier(widget.status);

  @override
  void dispose() {
    _status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<PagedCubit<StickerModel>>();
    return ZuneScaffold(
      title: l10n.uploads.toLowerCase(),
      onRefresh: cubit.load,
      onNearEnd: cubit.loadMore,
      fab: BlobFab(
        icon: Assets.svgs.lucide.upload,
        label: l10n.uploadSticker,
        onTap: () async {
          await context.push(RouteNames.upload);
          await cubit.load();
        },
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(bottom: Gap.l),
          sliver: SliverToBoxAdapter(
            child: ValueListenableBuilder(
              valueListenable: _status,
              builder: (context, value, _) => PillRow<String?>(
                value: value,
                onChanged: (v) {
                  _status.value = v;
                  cubit.replace(UploadsView._fetch(v));
                },
                choices: [
                  (value: null, label: l10n.all),
                  (value: Moderation.pending, label: l10n.statusPending),
                  (value: Moderation.needsEdit, label: l10n.statusNeedsEdit),
                  (value: Moderation.approved, label: l10n.statusLive),
                  (value: Moderation.rejected, label: l10n.statusRejected),
                ],
              ),
            ),
          ),
        ),
        BlocBuilder<PagedCubit<StickerModel>, PagedState<StickerModel>>(
          builder: (context, state) => PagedSliver(
            state: state,
            onRetry: cubit.load,
            onMore: cubit.loadMore,
            empty: ValueListenableBuilder(
              valueListenable: _status,
              builder: (context, value, _) => MessageView(
                title: l10n.nothingHereYet,
                body: value == null ? l10n.noUploadsBody : null,
              ),
            ),
            itemBuilder: (context, s) => StickerTile(
              sticker: s,
              status: stickerStatus(context, s) ?? l10n.statusLive,
            ),
          ),
        ),
      ],
    );
  }
}
