import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/stickers/sticker_form_cubit.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Required fields that are still empty, by label.
List<String> missingDetails(BuildContext context, StickerDetailsForm form) => [
  if (!form.hasTitle) context.l10n.title,
  if (!form.hasCredit) context.l10n.blobber,
];

/// Title, credit, category and the rest. Upload, remix and edit share it.
class StickerDetailsFields extends StatelessWidget {
  const StickerDetailsFields({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StickerFormCubit>();
    final form = context.watch<StickerFormCubit>().state;
    final l10n = context.l10n;
    final categories = context.select((LibraryCubit c) => c.state.categories);
    const gap = SizedBox(height: Gap.l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          label: l10n.title,
          initialValue: form.title,
          maxLength: StickerDetailsForm.maxTitle,
          onChanged: (v) => cubit.change(cubit.state.copyWith(title: v)),
        ),
        gap,
        FieldGroup(
          label: l10n.whoMadeIt,
          child: PillRow<Credit>(
            wrap: true,
            value: form.credit,
            onChanged: (v) => cubit.change(cubit.state.copyWith(credit: v)),
            choices: [
              (value: Credit.self, label: l10n.madeByMe),
              (value: Credit.other, label: l10n.madeByOther),
              (value: Credit.none, label: l10n.madeByUnknown),
            ],
          ),
        ),
        if (form.credit == Credit.other) ...[
          gap,
          BlobberField(
            label: l10n.blobber,
            help: l10n.creditHelp,
            name: form.blobberName,
            onPicked: ({id, required name}) =>
                cubit.change(cubit.state.creditTo(id: id, name: name)),
          ),
          gap,
          AppField(
            label: l10n.sourceLink,
            initialValue: form.sourceUrl,
            hint: 'https://',
            keyboardType: TextInputType.url,
            autocorrect: false,
            onChanged: (v) => cubit.change(cubit.state.copyWith(sourceUrl: v)),
          ),
        ],
        gap,
        FieldGroup(
          label: l10n.category,
          child: PillRow<String?>(
            wrap: true,
            value: form.categoryId,
            onChanged: (v) =>
                cubit.change(cubit.state.copyWith(categoryId: () => v)),
            choices: [
              (value: null, label: l10n.none),
              for (final c in categories)
                (value: c.id, label: c.label(context.l10n)),
            ],
          ),
        ),
        gap,
        TagField(
          tags: form.tags,
          onChanged: (v) => cubit.change(cubit.state.copyWith(tags: v)),
        ),
        gap,
        AppField(
          label: l10n.description,
          initialValue: form.description,
          maxLines: 3,
          onChanged: (v) => cubit.change(cubit.state.copyWith(description: v)),
        ),
        gap,
        FieldGroup(
          label: l10n.whoCanSee,
          help: switch (form.visibility) {
            StickerVisibility.public => l10n.publicHelp,
            StickerVisibility.unlisted => l10n.unlistedHelp,
            StickerVisibility.private => l10n.privateHelp,
          },
          child: PillRow<StickerVisibility>(
            wrap: true,
            value: form.visibility,
            onChanged: (v) => cubit.change(cubit.state.copyWith(visibility: v)),
            choices: [
              (value: StickerVisibility.public, label: l10n.public),
              (value: StickerVisibility.unlisted, label: l10n.unlisted),
              (value: StickerVisibility.private, label: l10n.private),
            ],
          ),
        ),
      ],
    );
  }
}
