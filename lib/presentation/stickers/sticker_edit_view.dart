import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/stickers/sticker_form_cubit.dart';
import 'package:blob_flutter/presentation/stickers/sticker_details_fields.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef _Editable = ({StickerModel sticker, StickerDetailsForm form});

class StickerEditView extends StatelessWidget {
  const StickerEditView({super.key, required this.idOrSlug});

  final String idOrSlug;

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.editDetails;
    return AuthGate(
      title: title,
      child: BlocProvider(
        create: (context) {
          context.read<LibraryCubit>().loadCategories();
          return ItemCubit<_Editable>(() async {
            final (sticker, mine) = await (
              StickersRepo.get(idOrSlug),
              BlobbersRepo.me(),
            ).wait;
            final s = sticker.data;
            if (s == null) return (data: null, error: sticker.error);
            final form = StickerDetailsForm.fromSticker(
              s,
              credit: s.blobberId == null
                  ? Credit.none
                  : s.blobberId == mine.data?.id
                  ? Credit.self
                  : Credit.other,
            );
            return (data: (sticker: s, form: form), error: null);
          })..load();
        },
        child: BlocBuilder<ItemCubit<_Editable>, ItemState<_Editable>>(
          builder: (context, state) {
            final data = state.data;
            if (data == null) {
              return ZuneScaffold(
                title: title.toLowerCase(),
                slivers: [
                  SliverToBoxAdapter(
                    child: state.loading
                        ? const Padding(
                            padding: EdgeInsets.all(Gap.xl),
                            child: Center(child: BlobSpinner()),
                          )
                        : MessageView.error(
                            context,
                            state.error,
                            onRetry: context.read<ItemCubit<_Editable>>().load,
                          ),
                  ),
                ],
              );
            }
            return MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => StickerFormCubit(data.form)),
                BlocProvider(create: (_) => SubmitCubit()),
              ],
              child: _EditForm(sticker: data.sticker, original: data.form),
            );
          },
        ),
      ),
    );
  }
}

class _EditForm extends StatelessWidget {
  const _EditForm({required this.sticker, required this.original});

  final StickerModel sticker;
  final StickerDetailsForm original;

  Future<void> _save(BuildContext context) async {
    final form = context.read<StickerFormCubit>().state;
    final r = await context.read<SubmitCubit>().submit(
      () => StickersRepo.update(sticker.id, form),
    );
    if (r == null || !context.mounted) return;
    if (r.error != null) return context.toastError(r.error);
    context.toast(context.l10n.savedForReview);
    XUtils.safePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<StickerFormCubit>().state;
    final busy = context.watch<SubmitCubit>().state.busy;
    final changed = form != original;
    return DiscardGuard(
      changed: changed,
      child: ZuneScaffold(
        title: context.l10n.editDetails.toLowerCase(),
        bottom: SubmitBar(
          label: context.l10n.save,
          busy: busy,
          missing: missingDetails(context, form),
          onPressed: changed ? () => _save(context) : null,
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            sliver: SliverList.list(
              children: [
                if (stickerStatus(context, sticker) != null)
                  StatusBanner(sticker: sticker)
                else
                  NoticeBox(title: context.l10n.editSendsToReview),
                const SizedBox(height: Gap.l),
                const StickerDetailsFields(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
