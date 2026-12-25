import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// "That blobber is me": asks an admin to link an unclaimed blobber.
class BlobberLinkView extends StatelessWidget {
  const BlobberLinkView({super.key});

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.linkBlobber,
    child: BlocProvider(create: (_) => SubmitCubit(), child: const _Form()),
  );
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _blobber = ValueNotifier<({String id, String name})?>(null);
  final _message = TextEditingController();

  @override
  void dispose() {
    _blobber.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final r = await context.read<SubmitCubit>().submit(
      () => BlobbersRepo.requestAssociation(
        blobberId: _blobber.value!.id,
        message: _message.text.trim(),
      ),
    );
    if (r == null || r.error != null || !mounted) return;
    context.toast(context.l10n.linkRequestSent);
    XUtils.safePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final submit = context.watch<SubmitCubit>().state;
    return ListenableBuilder(
      listenable: Listenable.merge([_blobber, _message]),
      builder: (context, _) {
        final picked = _blobber.value;
        return DiscardGuard(
          changed: picked != null || _message.text.isNotEmpty,
          child: ZuneScaffold(
            title: l10n.titleLink.toLowerCase(),
            bottom: SubmitBar(
              label: l10n.sendRequest,
              busy: submit.busy,
              missing: [if (picked == null) l10n.blobber],
              onPressed: _send,
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverList.list(
                  children: [
                    Text(
                      l10n.linkBlobberBody,
                      style: context.text.bodyLarge!.copyWith(
                        color: context.blob.secondary,
                      ),
                    ),
                    const SizedBox(height: Gap.l),
                    BlobberField(
                      label: l10n.blobber,
                      name: picked?.name,
                      allowNew: false,
                      where: (b) => !b.linked,
                      onPicked: ({id, required name}) =>
                          _blobber.value = (id: id!, name: name),
                    ),
                    const SizedBox(height: Gap.l),
                    AppField(
                      label: l10n.message,
                      controller: _message,
                      maxLines: 3,
                      hint: l10n.linkBlobberHint,
                    ),
                  ],
                ),
              ),
              if (submit.error != null)
                SliverToBoxAdapter(child: InlineError(error: submit.error!)),
            ],
          ),
        );
      },
    );
  }
}
