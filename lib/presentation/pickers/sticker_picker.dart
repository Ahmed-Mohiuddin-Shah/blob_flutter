import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/favourites/favourites_repo.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:blob_flutter/logic/pickers/selection_cubit.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum _Source { all, favourites, mine }

/// Pick stickers for a sheet, in order. Needs a
/// `SelectionCubit<StickerModel>` above it.
class StickerPicker extends StatefulWidget {
  const StickerPicker({
    super.key,
    required this.title,
    required this.bottom,
    this.intro,
  });

  final String title;
  final Widget bottom;
  final Widget? intro;

  @override
  State<StickerPicker> createState() => _StickerPickerState();
}

class _StickerPickerState extends State<StickerPicker> {
  final _source = ValueNotifier(_Source.all);
  final _query = TextEditingController();
  late final _list = PagedCubit<StickerModel>(_fetch)..load();

  Future<ApiResult<CursorPage<StickerModel>>> _fetch(String? cursor) async {
    final q = _query.text.trim();
    return switch (_source.value) {
      _Source.all => await StickersRepo.list(q: q, cursor: cursor),
      _Source.mine => await StickersRepo.list(
        q: q,
        cursor: cursor,
        mine: true,
        status: Moderation.approved,
      ),
      _Source.favourites => await _favourites(q, cursor),
    };
  }

  static Future<ApiResult<CursorPage<StickerModel>>> _favourites(
    String q,
    String? cursor,
  ) async {
    final r = await FavouritesRepo.list(q: q, cursor: cursor);
    final page = r.data;
    if (page == null) return (data: null, error: r.error);
    return (
      data: CursorPage(
        items: [
          for (final i in page.items)
            if (i.type == SubjectType.sticker) i.toSticker(),
        ],
        nextCursor: page.nextCursor,
      ),
      error: null,
    );
  }

  void _reload() => _list.replace(_fetch);

  @override
  void dispose() {
    _source.dispose();
    _query.dispose();
    _list.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final signedIn = context.select((AuthCubit c) => c.state.isSignedIn);
    context.watch<SelectionCubit<StickerModel>>();
    return DiscardGuard(
      changed: context.read<SelectionCubit<StickerModel>>().isChanged,
      child: ZuneScaffold(
        title: widget.title.toLowerCase(),
        bottom: widget.bottom,
        onNearEnd: _list.loadMore,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            sliver: SliverList.list(
              children: [
                ?widget.intro,
                SearchInput(
                  controller: _query,
                  hint: l10n.searchStickers,
                  onSubmitted: _reload,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (signedIn)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Gap.m),
                child: ValueListenableBuilder(
                  valueListenable: _source,
                  builder: (context, value, _) => PillRow<_Source>(
                    value: value,
                    onChanged: (v) {
                      _source.value = v;
                      _reload();
                    },
                    choices: [
                      (value: _Source.all, label: l10n.all),
                      (value: _Source.favourites, label: l10n.favourites),
                      (value: _Source.mine, label: l10n.mine),
                    ],
                  ),
                ),
              ),
            ),
          BlocBuilder<PagedCubit<StickerModel>, PagedState<StickerModel>>(
            bloc: _list,
            builder: (context, state) => PagedSliver(
              state: state,
              columns: context.gridColumns + 1,
              captionLines: 0,
              onRetry: _list.load,
              onMore: _list.loadMore,
              empty: MessageView(
                title: l10n.noStickersTitle,
                body: l10n.noStickersToPick,
              ),
              itemBuilder: (_, s) => _PickTile(sticker: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickTile extends StatelessWidget {
  const _PickTile({required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SelectionCubit<StickerModel>, List<StickerModel>>(
        builder: (context, _) {
          final cubit = context.read<SelectionCubit<StickerModel>>();
          final at = cubit.indexOf(sticker);
          return PressBuilder(
            label: sticker.displayTitle,
            selected: at >= 0,
            onTap: () {
              if (!cubit.toggle(sticker)) {
                context.toastProblem(context.l10n.pickLimit(cubit.max));
              }
            },
            builder: (_, pressed) => Stack(
              children: [
                StickerWell(
                  id: sticker.id,
                  imageUrl: sticker.previewUrl,
                  type: sticker.type,
                  pressed: pressed,
                  selected: at >= 0,
                ),
                if (at >= 0) PickNumber(at + 1),
              ],
            ),
          );
        },
      );
}

/// Position in the selection.
class PickNumber extends StatelessWidget {
  const PickNumber(this.number, {super.key});

  final int number;

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    end: 2,
    top: 2,
    child: Container(
      constraints: const BoxConstraints(minWidth: 28),
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: context.blob.ink,
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: context.text.labelMedium!.copyWith(color: context.blob.paper),
      ),
    ),
  );
}
