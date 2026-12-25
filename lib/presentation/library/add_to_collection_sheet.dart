import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/logic/collections/collection_picker_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AddToCollectionSheet extends StatelessWidget {
  const AddToCollectionSheet({
    super.key,
    required this.item,
    this.intro,
    this.closeWhenAdded = false,
  });

  final SubjectKey item;
  final String? intro;

  /// One tap is enough: closes with the slug of the collection that holds the
  /// item now.
  final bool closeWhenAdded;

  static Future<void> _pick(BuildContext context, CollectionModel c) async {
    final cubit = context.read<CollectionPickerCubit>();
    if (!cubit.state.holding.contains(c.id)) await cubit.toggle(c);
    if (context.mounted && cubit.state.holding.contains(c.id)) {
      Navigator.pop(context, c.slug);
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => CollectionPickerCubit(item)..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: BlocBuilder<CollectionPickerCubit, CollectionPickerState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (intro != null) ...[
            Text(
              intro!,
              style: context.text.bodyLarge!.copyWith(
                color: context.blob.secondary,
              ),
            ),
            const SizedBox(height: Gap.m),
          ],
          _NewCollectionField(
            onCreated: closeWhenAdded ? (c) => _pick(context, c) : null,
          ),
          if (state.error != null)
            InlineError(
              error: state.error!,
              onRetry: state.collections.isEmpty
                  ? context.read<CollectionPickerCubit>().load
                  : null,
            ),
          const SizedBox(height: Gap.s),
          if (state.loading && state.collections.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.l),
              child: Center(child: BlobSpinner()),
            ),
          for (final c in state.collections)
            _CollectionRow(
              collection: c,
              state: state,
              onTap: () => closeWhenAdded
                  ? _pick(context, c)
                  : context.read<CollectionPickerCubit>().toggle(c),
            ),
        ],
      ),
    ),
  );
}

class _CollectionRow extends StatelessWidget {
  const _CollectionRow({
    required this.collection,
    required this.state,
    required this.onTap,
  });

  final CollectionModel collection;
  final CollectionPickerState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = collection;
    final holds = state.holding.contains(c.id);
    final full = !holds && c.itemCount >= CollectionModel.maxItems;
    return Semantics(
      checked: holds,
      child: ActionRow(
        label: c.displayTitle,
        detail: full
            ? context.l10n.collectionFull
            : context.l10n.itemCount(c.itemCount),
        onTap: full ? null : onTap,
        trailing: SizedBox.square(
          dimension: 48,
          child: state.saving.contains(c.id)
              ? const Center(child: BlobSpinner(size: 26))
              : holds
              ? Center(
                  child: AppIcon(
                    Assets.svgs.lucide.check,
                    size: 26,
                    color: context.blob.success,
                  ),
                )
              : full
              ? null
              : Center(
                  child: AppIcon(
                    Assets.svgs.lucide.plus,
                    color: context.blob.secondary,
                  ),
                ),
        ),
      ),
    );
  }
}

class _NewCollectionField extends StatefulWidget {
  const _NewCollectionField({this.onCreated});

  final ValueChanged<CollectionModel>? onCreated;

  @override
  State<_NewCollectionField> createState() => _NewCollectionFieldState();
}

class _NewCollectionFieldState extends State<_NewCollectionField> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final picker = context.read<CollectionPickerCubit>();
    await context.read<SubmitCubit>().submit(() async {
      final created = await picker.createWithItem(name);
      if (created != null) {
        _name.clear();
        widget.onCreated?.call(created);
      }
      return (data: null, error: null);
    });
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: AppField(
          label: context.l10n.newCollection,
          controller: _name,
          hint: context.l10n.collectionNameHint,
          onSubmitted: (_) => _create(),
        ),
      ),
      const SizedBox(width: 12),
      BlocBuilder<SubmitCubit, SubmitState>(
        builder: (context, submit) => BlobButton(
          label: context.l10n.create,
          busy: submit.busy,
          onPressed: _create,
        ),
      ),
    ],
  );
}
