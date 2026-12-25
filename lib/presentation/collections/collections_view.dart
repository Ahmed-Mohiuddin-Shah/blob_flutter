import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_fab.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CollectionsView extends StatelessWidget {
  const CollectionsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PagedCubit<CollectionModel>(
      (cursor) => CollectionsRepo.list(cursor: cursor),
    )..load(),
    child:
        BlocBuilder<PagedCubit<CollectionModel>, PagedState<CollectionModel>>(
          builder: (context, state) {
            final cubit = context.read<PagedCubit<CollectionModel>>();
            final l10n = context.l10n;
            return ZuneScaffold(
              title: l10n.collections.toLowerCase(),
              isTab: true,
              onRefresh: cubit.load,
              onNearEnd: cubit.loadMore,
              fab: BlobFab(
                needsUpload: false,
                icon: Assets.svgs.lucide.plus,
                label: l10n.newCollection,
                onTap: () async {
                  await context.push(RouteNames.collectionsNew);
                  await cubit.load();
                },
              ),
              slivers: [
                PagedSliver(
                  state: state,
                  onRetry: cubit.load,
                  onMore: cubit.loadMore,
                  empty: MessageView(
                    title: l10n.noCollectionsTitle,
                    body: l10n.noCollectionsBody,
                  ),
                  itemBuilder: (_, c) => CollectionTile(collection: c),
                ),
              ],
            );
          },
        ),
  );
}
