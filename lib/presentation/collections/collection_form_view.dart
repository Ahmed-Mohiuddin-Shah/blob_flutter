import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// New collection, or the details of [existing].
class CollectionFormView extends StatelessWidget {
  const CollectionFormView({super.key, this.existing});

  final CollectionModel? existing;

  @override
  Widget build(BuildContext context) => AuthGate(
    title: existing == null
        ? context.l10n.newCollection
        : context.l10n.editCollection,
    child: BlocProvider(
      create: (_) => SubmitCubit(),
      child: _CollectionForm(existing: existing),
    ),
  );
}

class _CollectionForm extends StatefulWidget {
  const _CollectionForm({this.existing});

  final CollectionModel? existing;

  @override
  State<_CollectionForm> createState() => _CollectionFormState();
}

class _CollectionFormState extends State<_CollectionForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late final _tags = ValueNotifier(widget.existing?.tags ?? const <String>[]);

  late final _all = Listenable.merge([_name, _description, _tags]);

  bool get _changed {
    final e = widget.existing;
    return _name.text != (e?.name ?? '') ||
        _description.text != (e?.description ?? '') ||
        !listEquals(_tags.value, e?.tags ?? const []);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final submit = context.read<SubmitCubit>();
    final name = _name.text.trim();
    final description = _description.text.trim();
    final slug = widget.existing?.slug;
    if (slug != null) {
      final r = await submit.submit(
        () => CollectionsRepo.update(
          slug,
          name: name,
          description: description,
          tags: _tags.value,
        ),
      );
      if (r != null && r.error == null && mounted) XUtils.safePop(context);
      return;
    }
    final ApiResult<CollectionModel>? r = await submit.submit(
      () => CollectionsRepo.create(
        name: name,
        description: description,
        tags: _tags.value,
      ),
    );
    final created = r?.data;
    if (created != null && mounted) {
      context.pushReplacement(
        RouteNames.collection(created.slug ?? created.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final submit = context.watch<SubmitCubit>().state;
    final isNew = widget.existing == null;
    return ListenableBuilder(
      listenable: _all,
      builder: (context, child) =>
          DiscardGuard(changed: _changed, child: child!),
      child: ZuneScaffold(
        title: (isNew ? l10n.newCollection : l10n.editCollection).toLowerCase(),
        bottom: ListenableBuilder(
          listenable: _name,
          builder: (context, _) => SubmitBar(
            label: isNew ? l10n.create : l10n.save,
            busy: submit.busy,
            missing: [if (_name.text.trim().isEmpty) l10n.name],
            onPressed: _save,
          ),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            sliver: SliverList.list(
              children: [
                AppField(
                  label: l10n.name,
                  controller: _name,
                  hint: l10n.collectionNameHint,
                  maxLength: 120,
                ),
                const SizedBox(height: Gap.l),
                AppField(
                  label: l10n.description,
                  controller: _description,
                  maxLines: 3,
                ),
                const SizedBox(height: Gap.l),
                ValueListenableBuilder(
                  valueListenable: _tags,
                  builder: (_, tags, _) =>
                      TagField(tags: tags, onChanged: (v) => _tags.value = v),
                ),
              ],
            ),
          ),
          if (submit.error != null)
            SliverToBoxAdapter(child: InlineError(error: submit.error!)),
        ],
      ),
    );
  }
}
