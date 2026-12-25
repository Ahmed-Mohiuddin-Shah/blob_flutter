import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/blobbers/blobber_row.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Everyone who makes stickers.
class BlobbersView extends StatelessWidget {
  const BlobbersView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PagedCubit<BlobberModel>((c) => BlobbersRepo.list(cursor: c))..load(),
    child: const _Directory(),
  );
}

class _Directory extends StatefulWidget {
  const _Directory();

  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<PagedCubit<BlobberModel>>();
    return ZuneScaffold(
      title: l10n.blobbers.toLowerCase(),
      isTab: true,
      onRefresh: cubit.load,
      onNearEnd: cubit.loadMore,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.l),
          sliver: SliverToBoxAdapter(
            child: SearchInput(
              controller: _query,
              hint: l10n.findBlobber,
              onSubmitted: () {
                final q = _query.text.trim();
                cubit.replace((c) => BlobbersRepo.list(q: q, cursor: c));
              },
            ),
          ),
        ),
        BlocBuilder<PagedCubit<BlobberModel>, PagedState<BlobberModel>>(
          builder: (context, state) => PagedSliver.list(
            state: state,
            onRetry: cubit.load,
            onMore: cubit.loadMore,
            empty: MessageView(
              title: l10n.noBlobbersTitle,
              body: l10n.noBlobbersBody,
            ),
            itemBuilder: (_, b) => BlobberRow(blobber: b),
          ),
        ),
      ],
    );
  }
}
