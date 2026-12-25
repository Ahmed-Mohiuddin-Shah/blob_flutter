import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/logic/pickers/suggest_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Label above a control, help below it.
class FieldGroup extends StatelessWidget {
  const FieldGroup({
    super.key,
    required this.label,
    required this.child,
    this.help,
  });

  final String label;
  final Widget child;
  final String? help;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: context.text.titleSmall),
      const SizedBox(height: 8),
      child,
      if (help != null) ...[
        const SizedBox(height: 6),
        Text(help!, style: context.text.bodySmall),
      ],
    ],
  );
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.help,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.maxLength,
    this.maxLines = 1,
    this.keyboardType,
    this.autofill,
    this.autocorrect = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? help;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;
  final int maxLines;
  final TextInputType? keyboardType;
  final Iterable<String>? autofill;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) => FieldGroup(
    label: label,
    help: help,
    child: Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        initialValue: initialValue,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        maxLines: maxLines == 1 ? 1 : null,
        minLines: maxLines,
        keyboardType:
            keyboardType ?? (maxLines > 1 ? TextInputType.multiline : null),
        autofillHints: autofill,
        autocorrect: autocorrect,
        inputFormatters: [
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        style: context.text.bodyLarge,
        decoration: InputDecoration(hintText: hint, errorText: error),
      ),
    ),
  );
}

/// Search box above a list.
class SearchInput extends StatelessWidget {
  const SearchInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => onSubmitted(),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: Padding(
        padding: const EdgeInsetsDirectional.only(start: 18, end: 10),
        child: AppIcon(Assets.svgs.lucide.search, size: 20),
      ),
      prefixIconConstraints: const BoxConstraints(),
    ),
  );
}

/// Tags as pills, with suggestions from tags that exist. Saved in capitals.
class TagField extends StatelessWidget {
  const TagField({super.key, required this.tags, required this.onChanged});

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SuggestCubit<String>(StickersRepo.tags),
    child: _TagFieldBody(tags: tags, onChanged: onChanged),
  );
}

class _TagFieldBody extends StatefulWidget {
  const _TagFieldBody({required this.tags, required this.onChanged});

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_TagFieldBody> createState() => _TagFieldBodyState();
}

class _TagFieldBodyState extends State<_TagFieldBody> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final added = raw
        .split(',')
        .map((t) => t.trim().toUpperCase())
        .where((t) => t.isNotEmpty);
    widget.onChanged({...widget.tags, ...added}.toList());
    _input.clear();
    context.read<SuggestCubit<String>>().clear();
  }

  @override
  Widget build(BuildContext context) => FieldGroup(
    label: context.l10n.tags,
    help: context.l10n.tagsHelp,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _input,
          textCapitalization: TextCapitalization.characters,
          onChanged: (v) => v.endsWith(',')
              ? _add(v)
              : context.read<SuggestCubit<String>>().type(v),
          onSubmitted: _add,
          decoration: InputDecoration(
            hintText: context.l10n.addTag,
            suffixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: BlobIconButton(
                icon: Assets.svgs.lucide.plus,
                label: context.l10n.addTag,
                onPressed: () => _add(_input.text),
              ),
            ),
          ),
        ),
        BlocBuilder<SuggestCubit<String>, List<String>>(
          builder: (context, found) {
            final fresh = found
                .where((t) => !widget.tags.contains(t.toUpperCase()))
                .take(6);
            if (fresh.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 4,
                children: [
                  for (final t in fresh)
                    TextButton(onPressed: () => _add(t), child: Text(t)),
                ],
              ),
            );
          },
        ),
        if (widget.tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in widget.tags)
                  Semantics(
                    label: context.l10n.removeNamed(t),
                    excludeSemantics: true,
                    button: true,
                    onTap: () => widget.onChanged([...widget.tags]..remove(t)),
                    child: BlobPill(
                      label: t,
                      onTap: () =>
                          widget.onChanged([...widget.tags]..remove(t)),
                      trailing: AppIcon(Assets.svgs.lucide.x, size: 16),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Finds a blobber by name. With [allowNew], a name nobody has can be used.
class BlobberField extends StatelessWidget {
  const BlobberField({
    super.key,
    required this.label,
    required this.onPicked,
    this.name,
    this.help,
    this.allowNew = true,
    this.where,
  });

  final String label;
  final String? name;
  final String? help;
  final bool allowNew;
  final bool Function(BlobberModel b)? where;

  /// [id] is null for a new name.
  final void Function({String? id, required String name}) onPicked;

  @override
  Widget build(BuildContext context) => FieldGroup(
    label: label,
    help: help,
    child: Material(
      color: context.blob.surface,
      borderRadius: BorderRadius.circular(Corner.field),
      child: InkWell(
        borderRadius: BorderRadius.circular(Corner.field),
        onTap: () => showBlobSheet<void>(
          context,
          title: label,
          builder: (sheet) => BlocProvider(
            create: (_) => SuggestCubit<BlobberModel>(BlobbersRepo.typeahead),
            child: _BlobberSearch(
              allowNew: allowNew,
              where: where,
              onPicked: ({id, required name}) {
                Navigator.pop(sheet);
                onPicked(id: id, name: name);
              },
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name ?? context.l10n.findBlobber,
                  style: context.text.bodyLarge!.copyWith(
                    color: name == null ? context.blob.secondary : null,
                  ),
                ),
              ),
              AppIcon(Assets.svgs.lucide.search, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BlobberSearch extends StatefulWidget {
  const _BlobberSearch({
    required this.allowNew,
    required this.where,
    required this.onPicked,
  });

  final bool allowNew;
  final bool Function(BlobberModel b)? where;
  final void Function({String? id, required String name}) onPicked;

  @override
  State<_BlobberSearch> createState() => _BlobberSearchState();
}

class _BlobberSearchState extends State<_BlobberSearch> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _input,
        autofocus: true,
        decoration: InputDecoration(hintText: context.l10n.findBlobber),
        onChanged: context.read<SuggestCubit<BlobberModel>>().type,
      ),
      const SizedBox(height: 8),
      BlocBuilder<SuggestCubit<BlobberModel>, List<BlobberModel>>(
        builder: (context, found) {
          final shown = found.where(widget.where ?? (_) => true);
          return ListenableBuilder(
            listenable: _input,
            builder: (context, _) {
              final typed = _input.text.trim();
              final taken = found.any(
                (b) => b.displayTitle.toLowerCase() == typed.toLowerCase(),
              );
              return Column(
                children: [
                  for (final b in shown)
                    ActionRow(
                      icon: Assets.svgs.lucide.user,
                      label: b.displayTitle,
                      onTap: () =>
                          widget.onPicked(id: b.id, name: b.displayTitle),
                    ),
                  if (widget.allowNew && typed.isNotEmpty && !taken)
                    ActionRow(
                      icon: Assets.svgs.lucide.userPlus,
                      label: context.l10n.useNewBlobber(typed),
                      onTap: () => widget.onPicked(name: typed),
                    ),
                ],
              );
            },
          );
        },
      ),
    ],
  );
}
