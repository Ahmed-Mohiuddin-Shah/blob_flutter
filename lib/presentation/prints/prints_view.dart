import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/prints/prints_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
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

/// Sheets and packs: everyone's, or the user's own with [mine].
class PrintsView extends StatelessWidget {
  const PrintsView({super.key, this.mine = false});

  final bool mine;

  @override
  Widget build(BuildContext context) {
    final body = BlocProvider(
      create: (_) => PagedCubit<PrintModel>(
        (cursor) =>
            PrintsRepo.list(PrintKind.sheet, cursor: cursor, mine: mine),
      )..load(),
      child: _PrintsBody(mine: mine),
    );
    return mine ? AuthGate(title: context.l10n.myPrints, child: body) : body;
  }
}

class _PrintsBody extends StatefulWidget {
  const _PrintsBody({required this.mine});

  final bool mine;

  @override
  State<_PrintsBody> createState() => _PrintsBodyState();
}

class _PrintsBodyState extends State<_PrintsBody> {
  final _kind = ValueNotifier(PrintKind.sheet);

  @override
  void dispose() {
    _kind.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PagedCubit<PrintModel>>();
    final l10n = context.l10n;
    return ValueListenableBuilder(
      valueListenable: _kind,
      builder: (context, kind, _) {
        final isSheet = kind == PrintKind.sheet;
        return ZuneScaffold(
          title: (widget.mine ? l10n.myPrints : l10n.prints).toLowerCase(),
          isTab: !widget.mine,
          onRefresh: cubit.load,
          onNearEnd: cubit.loadMore,
          fab: BlobFab(
            icon: Assets.svgs.lucide.plus,
            label: isSheet ? l10n.newSheet : l10n.newPack,
            onTap: () async {
              await context.push(
                isSheet
                    ? RouteNames.printsSheetsNew
                    : RouteNames.printsPacksNew,
              );
              await cubit.load();
            },
          ),
          slivers: [
            SliverToBoxAdapter(
              child: PivotRow<PrintKind>(
                value: kind,
                onChanged: (k) {
                  _kind.value = k;
                  cubit.replace(
                    (cursor) =>
                        PrintsRepo.list(k, cursor: cursor, mine: widget.mine),
                  );
                },
                choices: [
                  (value: PrintKind.sheet, label: l10n.sheets),
                  (value: PrintKind.pack, label: l10n.packs),
                ],
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: Gap.m)),
            BlocBuilder<PagedCubit<PrintModel>, PagedState<PrintModel>>(
              builder: (context, state) => PagedSliver(
                state: state,
                aspect: 3 / 4,
                onRetry: cubit.load,
                onMore: cubit.loadMore,
                empty: MessageView(
                  title: isSheet ? l10n.noSheetsTitle : l10n.noPacksTitle,
                  body: isSheet ? l10n.noSheetsBody : l10n.noPacksBody,
                ),
                itemBuilder: (_, p) =>
                    PrintTile(print: p, showStatus: widget.mine),
              ),
            ),
          ],
        );
      },
    );
  }
}
