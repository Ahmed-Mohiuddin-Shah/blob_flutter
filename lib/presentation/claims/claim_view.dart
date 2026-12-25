import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// "The credit is missing or wrong."
class ClaimView extends StatelessWidget {
  const ClaimView({super.key, required this.stickerId, this.sticker});

  final String stickerId;
  final StickerModel? sticker;

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.fixCredit,
    child: BlocProvider(
      create: (_) => SubmitCubit(),
      child: _ClaimForm(stickerId: stickerId, sticker: sticker),
    ),
  );
}

class _ClaimForm extends StatefulWidget {
  const _ClaimForm({required this.stickerId, required this.sticker});

  final String stickerId;
  final StickerModel? sticker;

  @override
  State<_ClaimForm> createState() => _ClaimFormState();
}

class _ClaimFormState extends State<_ClaimForm> {
  late final _reason = ValueNotifier(
    widget.sticker?.author == null ? 'missing' : 'mislabeled',
  );
  final _blobber = ValueNotifier<({String? id, String name})?>(null);
  late final _name = TextEditingController(
    text: context.read<MeCubit>().state.me?.displayTitle,
  );
  late final _email = TextEditingController(
    text: context.read<MeCubit>().state.me?.email,
  );
  final _source = TextEditingController();
  final _message = TextEditingController();
  late final _all = Listenable.merge([
    _reason,
    _blobber,
    _name,
    _email,
    _source,
    _message,
  ]);

  @override
  void dispose() {
    for (final c in [_name, _email, _source, _message]) {
      c.dispose();
    }
    _reason.dispose();
    _blobber.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    String? filled(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final r = await context.read<SubmitCubit>().submit(
      () => StickersRepo.claim(
        widget.stickerId,
        reason: _reason.value,
        contactName: _name.text.trim(),
        contactEmail: _email.text.trim(),
        blobberId: _blobber.value!.id,
        blobberName: _blobber.value!.name,
        sourceUrl: filled(_source),
        message: filled(_message),
      ),
    );
    if (r == null || r.error != null || !mounted) return;
    context.toast(context.l10n.claimSent);
    XUtils.safePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final submit = context.watch<SubmitCubit>().state;
    final s = widget.sticker;
    const gap = SizedBox(height: Gap.l);
    return ListenableBuilder(
      listenable: _all,
      builder: (context, _) => DiscardGuard(
        changed:
            _blobber.value != null ||
            _source.text.isNotEmpty ||
            _message.text.isNotEmpty,
        child: ZuneScaffold(
          title: l10n.titleCredit.toLowerCase(),
          bottom: SubmitBar(
            label: l10n.sendClaim,
            busy: submit.busy,
            missing: [
              if (_blobber.value == null) l10n.whoMadeIt,
              if (_name.text.trim().isEmpty) l10n.yourName,
              if (!_email.text.contains('@')) l10n.yourEmail,
            ],
            onPressed: _send,
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              sliver: SliverList.list(
                children: [
                  if (s != null) ...[
                    Row(
                      children: [
                        SizedBox(
                          width: 96,
                          child: StickerWell(id: s.id, imageUrl: s.previewUrl),
                        ),
                        const SizedBox(width: Gap.m),
                        Expanded(
                          child: NameText(
                            s.displayTitle,
                            style: context.text.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    gap,
                  ],
                  FieldGroup(
                    label: l10n.whatIsWrong,
                    child: PillRow<String>(
                      wrap: true,
                      value: _reason.value,
                      onChanged: (v) => _reason.value = v,
                      choices: [
                        (value: 'missing', label: l10n.creditMissing),
                        (value: 'mislabeled', label: l10n.creditMislabeled),
                      ],
                    ),
                  ),
                  gap,
                  BlobberField(
                    label: l10n.whoMadeIt,
                    name: _blobber.value?.name,
                    onPicked: ({id, required name}) =>
                        _blobber.value = (id: id, name: name),
                  ),
                  gap,
                  AppField(
                    label: l10n.proofLink,
                    controller: _source,
                    help: l10n.proofLinkHelp,
                    hint: 'https://',
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                  ),
                  gap,
                  AppField(
                    label: l10n.message,
                    controller: _message,
                    maxLines: 3,
                  ),
                  gap,
                  AppField(
                    label: l10n.yourName,
                    controller: _name,
                    autofill: const [AutofillHints.name],
                  ),
                  gap,
                  AppField(
                    label: l10n.yourEmail,
                    help: l10n.yourEmailHelp,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofill: const [AutofillHints.email],
                    autocorrect: false,
                  ),
                ],
              ),
            ),
            if (submit.error != null)
              SliverToBoxAdapter(child: InlineError(error: submit.error!)),
          ],
        ),
      ),
    );
  }
}
