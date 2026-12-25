import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/favourites/favourites_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.favourites,
    child: BlocProvider(
      create: (_) =>
          PagedCubit<LibraryItem>((c) => FavouritesRepo.list(cursor: c))
            ..load(),
      child: BlocBuilder<PagedCubit<LibraryItem>, PagedState<LibraryItem>>(
        builder: (context, state) {
          final cubit = context.read<PagedCubit<LibraryItem>>();
          final l10n = context.l10n;
          return ZuneScaffold(
            title: l10n.favourites.toLowerCase(),
            onRefresh: cubit.load,
            onNearEnd: cubit.loadMore,
            slivers: [
              PagedSliver(
                state: state,
                onRetry: cubit.load,
                onMore: cubit.loadMore,
                empty: MessageView(
                  title: l10n.noFavouritesTitle,
                  body: l10n.noFavouritesBody,
                  action: l10n.browseStickers,
                  onAction: () => context.go(RouteNames.stickers),
                ),
                // An unfavourited tile stays until refresh, so it can be undone.
                itemBuilder: (_, i) => LibraryTile(item: i, favourited: true),
              ),
            ],
          );
        },
      ),
    ),
  );
}
