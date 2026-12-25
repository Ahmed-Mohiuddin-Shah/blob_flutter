import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Last step of a new sheet or pack. Needs a [SubmitCubit] above it.
class PrintNameView extends StatefulWidget {
  const PrintNameView({
    super.key,
    required this.title,
    required this.action,
    required this.onCreate,
    this.preview,
  });

  final String title;
  final String action;
  final Widget? preview;
  final void Function(String name, String description) onCreate;

  @override
  State<PrintNameView> createState() => _PrintNameViewState();
}

class _PrintNameViewState extends State<PrintNameView> {
  final _name = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final submit = context.watch<SubmitCubit>().state;
    final l10n = context.l10n;
    return PopScope(
      // Leaving mid-encode would hide whether it worked.
      canPop: !submit.busy,
      child: ZuneScaffold(
        title: widget.title.toLowerCase(),
        bottom: ListenableBuilder(
          listenable: _name,
          builder: (context, _) => SubmitBar(
            label: widget.action,
            busy: submit.busy,
            missing: [if (_name.text.trim().isEmpty) l10n.name],
            onPressed: () =>
                widget.onCreate(_name.text.trim(), _description.text.trim()),
          ),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            sliver: SliverList.list(
              children: [
                AppField(label: l10n.name, controller: _name, maxLength: 200),
                const SizedBox(height: Gap.l),
                AppField(
                  label: l10n.description,
                  controller: _description,
                  maxLines: 2,
                ),
                const SizedBox(height: Gap.m),
                Text(
                  submit.busy ? l10n.encodingBody : l10n.printsArePublic,
                  style: context.text.bodySmall,
                ),
                if (widget.preview != null) ...[
                  const SizedBox(height: Gap.l),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 420),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: context.blob.divider),
                        ),
                        child: widget.preview,
                      ),
                    ),
                  ),
                ],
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
