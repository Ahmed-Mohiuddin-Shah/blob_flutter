import 'dart:async';

import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:blob_flutter/configs/app/theme/app_theme.dart';
import 'package:blob_flutter/configs/routes/router.dart';
import 'package:blob_flutter/data/repositories/preferences/shared_prefs.dart';
import 'package:blob_flutter/l10n/app_localizations.dart';
import 'package:blob_flutter/logic/app_settings/app_settings_cubit.dart';
import 'package:blob_flutter/logic/theme/theme_cubit.dart';
import 'package:blob_flutter/multiple_bloc_provider.dart';
import 'package:blob_flutter/services/measure_bootstrap.dart';
import 'package:blob_flutter/presentation/widgets/liquid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfigs.init();
  await sharedPrefs.init();
  unawaited(Liquid.load());
  LicenseRegistry.addLicense(_fontLicences);
  await runWithMeasure(const MultipleBlocProviders(child: BlobApp()));
}

Stream<LicenseEntry> _fontLicences() async* {
  const files = {
    AppTheme.latin: 'assets/fonts/selawik/LICENSE.txt',
    AppTheme.urdu: 'assets/fonts/noto_naskh_arabic/OFL.txt',
  };
  for (final MapEntry(key: font, value: file) in files.entries) {
    yield LicenseEntryWithLineBreaks([font], await rootBundle.loadString(file));
  }
}

class BlobApp extends StatelessWidget {
  const BlobApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.select((AppSettingsCubit c) => c.state.locale);
    final mode = context.select((ThemeCubit c) => c.state.themeMode);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: locale,
      themeMode: mode,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      // Urdu has its own type, and the language is only known from here down.
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        // No page uses AppBar, so nothing else colours the clock and icons.
        return AnnotatedRegion(
          value: AppTheme.systemBars(brightness),
          child: Localizations.localeOf(context).languageCode == 'ur'
              ? Theme(
                  data: AppTheme.build(brightness, isUrdu: true),
                  child: child!,
                )
              : child!,
        );
      },
    );
  }
}
