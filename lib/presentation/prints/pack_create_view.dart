import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/prints/prints_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/pickers/selection_cubit.dart';
import 'package:blob_flutter/presentation/pickers/sticker_picker.dart';
import 'package:blob_flutter/presentation/prints/print_name_view.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Pick two or more sheets → name the pack.
class PackCreateView extends StatelessWidget {
  const PackCreateView({super.key});

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.newPack,
    needsUpload: true,
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SelectionCubit<PrintModel>(idOf: (p) => p.id, max: 50),
        ),
        BlocProvider(
          create: (_) => PagedCubit<PrintModel>(
            (cursor) => PrintsRepo.list(PrintKind.sheet, cursor: cursor),
          )..load(),
        ),
      ],
      child: const _PickSheets(),
    ),
  );
}

class _PickSheets extends StatefulWidget {
  const _PickSheets();

  @override
  State<_PickSheets> createState() => _PickSheetsState();
}

class _PickSheetsState extends State<_PickSheets> {
  final _mine = ValueNotifier(false);

  @override
  void dispose() {
    _mine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = context.read<PagedCubit<PrintModel>>();
    final selection = context.read<SelectionCubit<PrintModel>>();
    return BlocBuilder<SelectionCubit<PrintModel>, List<PrintModel>>(
      builder: (context, picked) => DiscardGuard(
        changed: picked.isNotEmpty,
        child: ZuneScaffold(
          title: l10n.newPack.toLowerCase(),
          onNearEnd: list.loadMore,
          bottom: BlobButton(
            label: picked.length < PrintModel.minPackSheets
                ? l10n.pickTwoSheets
                : l10n.continueCount(picked.length),
            kind: BlobButtonKind.primary,
            expand: true,
            onPressed: picked.length < PrintModel.minPackSheets
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BlocProvider(
                        create: (_) => SubmitCubit(),
                        child: _NamePack(sheets: picked),
                      ),
                    ),
                  ),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: ValueListenableBuilder(
                valueListenable: _mine,
                builder: (_, mine, _) => PillRow<bool>(
                  value: mine,
                  onChanged: (v) {
                    _mine.value = v;
                    list.replace(
                      (cursor) => PrintsRepo.list(
                        PrintKind.sheet,
                        cursor: cursor,
                        mine: v,
                      ),
                    );
                  },
                  choices: [
                    (value: false, label: l10n.all),
                    (value: true, label: l10n.mine),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: Gap.m)),
            BlocBuilder<PagedCubit<PrintModel>, PagedState<PrintModel>>(
              builder: (context, state) => PagedSliver(
                state: state,
                aspect: 3 / 4,
                captionLines: 1,
                onRetry: list.load,
                onMore: list.loadMore,
                empty: MessageView(
                  title: l10n.noSheetsTitle,
                  body: l10n.noSheetsBody,
                ),
                itemBuilder: (context, p) {
                  final at = selection.indexOf(p);
                  return Column(
                    children: [
                      PressBuilder(
                        label: p.displayTitle,
                        selected: at >= 0,
                        onTap: p.isFailed
                            ? () => context.toastProblem(l10n.printFailed)
                            : () => selection.toggle(p),
                        builder: (_, pressed) => Stack(
                          children: [
                            PrintPaper(
                              url: p.previewUrl,
                              pressed: pressed,
                              selected: at >= 0,
                              status: PrintTile.statusText(context, p),
                            ),
                            if (at >= 0) PickNumber(at + 1),
                          ],
                        ),
                      ),
                      TileCaption(title: p.displayTitle),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NamePack extends StatelessWidget {
  const _NamePack({required this.sheets});

  final List<PrintModel> sheets;

  Future<void> _create(
    BuildContext context,
    String name,
    String description,
  ) async {
    final router = GoRouter.of(context);
    final r = await context.read<SubmitCubit>().submit(
      () => PrintsRepo.createPack(
        name: name,
        description: description,
        sheetIds: [for (final s in sheets) s.id],
      ),
    );
    if (r == null || !context.mounted) return;
    // The same sheets were already packed: offer that pack instead.
    final existing = r.error?.statusCode == 409 ? r.error!.data['slug'] : null;
    if (existing is String) {
      return context.toast(
        r.error!.text(context.l10n),
        action: context.l10n.open,
        onAction: () => router.push(RouteNames.pack(existing)),
      );
    }
    final made = r.data;
    if (made == null) return;
    Navigator.pop(context);
    router.pushReplacement(RouteNames.pack(made.id));
  }

  @override
  Widget build(BuildContext context) => PrintNameView(
    title: context.l10n.titleName,
    action: context.l10n.createPack,
    onCreate: (name, description) => _create(context, name, description),
  );
}
