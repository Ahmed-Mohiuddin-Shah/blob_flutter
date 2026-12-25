import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/me/me_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/me/me_model.dart';
import 'package:blob_flutter/data/repositories/preferences/shared_prefs.dart';
import 'package:blob_flutter/logic/app_settings/app_settings_cubit.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/logic/common/submit_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/logic/theme/theme_cubit.dart';
import 'package:blob_flutter/presentation/stickers/sticker_detail_view.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final icons = Assets.svgs.lucide;
    return ZuneScaffold(
      title: l10n.settings.toLowerCase(),
      slivers: [
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: SliverToBoxAdapter(child: _Look()),
        ),
        SliverToBoxAdapter(child: SectionTitle(l10n.account)),
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: SliverToBoxAdapter(child: _Account()),
        ),
        SliverToBoxAdapter(child: SectionTitle(l10n.aboutBlob)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: SliverList.list(
            children: [
              ActionRow(
                icon: icons.info,
                label: l10n.about,
                chevron: true,
                onTap: () => context.push(RouteNames.about),
              ),
              ActionRow(
                icon: icons.fileText,
                label: l10n.terms,
                chevron: true,
                onTap: () => context.push(RouteNames.terms),
              ),
              ActionRow(
                icon: icons.shield,
                label: l10n.privacy,
                chevron: true,
                onTap: () => context.push(RouteNames.privacy),
              ),
              BlocProvider(
                create: (_) => ItemCubit<String>(() async {
                  final info = await PackageInfo.fromPlatform();
                  return (
                    data: '${info.version} (${info.buildNumber})',
                    error: null,
                  );
                })..load(),
                child: BlocBuilder<ItemCubit<String>, ItemState<String>>(
                  builder: (context, version) => ActionRow(
                    icon: icons.package,
                    label: l10n.licences,
                    detail: version.data == null
                        ? null
                        : l10n.version(version.data!),
                    chevron: true,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: l10n.appTitle,
                      applicationVersion: version.data,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Look extends StatelessWidget {
  const _Look();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.watch<ThemeCubit>();
    final settings = context.watch<AppSettingsCubit>();
    const gap = SizedBox(height: Gap.l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldGroup(
          label: l10n.theme,
          child: PillRow<ThemeMode>(
            wrap: true,
            value: theme.state.themeMode,
            onChanged: theme.setThemeMode,
            choices: [
              (value: ThemeMode.system, label: l10n.followPhone),
              (value: ThemeMode.light, label: l10n.light),
              (value: ThemeMode.dark, label: l10n.dark),
            ],
          ),
        ),
        gap,
        FieldGroup(
          label: l10n.language,
          child: PillRow<String?>(
            wrap: true,
            value: settings.state.locale?.languageCode,
            onChanged: (code) =>
                settings.setLocale(code == null ? null : Locale(code)),
            choices: [
              (value: null, label: l10n.followPhone),
              // Each language in its own name, readable whatever is on.
              (value: 'en', label: 'English'),
              (value: 'ur', label: 'اردو'),
            ],
          ),
        ),
        gap,
        FieldGroup(
          label: l10n.menuSide,
          help: l10n.menuSideHelp,
          child: PillRow<NavRailSide>(
            wrap: true,
            value: settings.state.navRailSide,
            onChanged: settings.setNavRailSide,
            choices: [
              (value: NavRailSide.left, label: l10n.left),
              (value: NavRailSide.right, label: l10n.right),
            ],
          ),
        ),
      ],
    );
  }
}

class _Account extends StatelessWidget {
  const _Account();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthCubit>().state;
    final me = context.watch<MeCubit>().state.me;
    if (!auth.isSignedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            auth.failed ? l10n.signInFailed : l10n.signInBody,
            style: context.text.bodyLarge!.copyWith(
              color: auth.failed ? context.blob.danger : context.blob.secondary,
            ),
          ),
          const SizedBox(height: Gap.m),
          BlobButton(
            label: l10n.signIn,
            kind: BlobButtonKind.primary,
            busy: auth.busy,
            onPressed: context.read<AuthCubit>().signIn,
          ),
        ],
      );
    }
    return Column(
      children: [
        if (me != null) ...[
          ActionRow(
            icon: Assets.svgs.lucide.user,
            label: me.displayTitle,
            detail: [?me.email, l10n.syncedFromSignIn].join('\n'),
          ),
          ActionRow(
            icon: Assets.svgs.lucide.atSign,
            label: me.username ?? '',
            detail: l10n.username,
            chevron: true,
            onTap: () => showBlobSheet<void>(
              context,
              title: l10n.username,
              builder: (_) => BlocProvider(
                create: (_) => SubmitCubit(),
                child: _UsernameForm(me: me),
              ),
            ),
          ),
        ],
        ActionRow(
          icon: Assets.svgs.lucide.logOut,
          label: l10n.signOut,
          onTap: () async {
            final auth = context.read<AuthCubit>();
            final sure = await confirmAction(
              context,
              title: l10n.signOutTitle,
              body: l10n.signOutBody,
              action: l10n.signOut,
            );
            if (sure) await auth.signOut();
          },
        ),
      ],
    );
  }
}

class _UsernameForm extends StatefulWidget {
  const _UsernameForm({required this.me});

  final MeModel me;

  @override
  State<_UsernameForm> createState() => _UsernameFormState();
}

class _UsernameFormState extends State<_UsernameForm> {
  late final _name = TextEditingController(text: widget.me.username);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final me = context.read<MeCubit>();
    final r = await context.read<SubmitCubit>().submit(
      () => MeRepo.patchUsername(_name.text.trim()),
    );
    if (r == null || r.error != null) return;
    await me.load();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final submit = context.watch<SubmitCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          label: context.l10n.username,
          controller: _name,
          maxLength: 50,
          autocorrect: false,
          help: context.l10n.usernameHelp,
          error: submit.error?.text(context.l10n),
        ),
        const SizedBox(height: Gap.l),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) {
            final typed = _name.text.trim();
            return BlobButton(
              label: context.l10n.save,
              busy: submit.busy,
              onPressed: typed.isEmpty || typed == widget.me.username
                  ? null
                  : _save,
            );
          },
        ),
      ],
    );
  }
}
