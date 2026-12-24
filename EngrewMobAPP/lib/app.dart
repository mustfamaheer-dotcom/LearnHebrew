import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/engrew_theme.dart';
import 'l10n/app_localizations.dart';

/// Root Engrew application widget managing reactive trilingual [Locale]
/// (`en` LTR, `he` RTL, `ar` RTL), adaptive Light/Dark [ThemeMode], and
/// declarative [GoRouter] navigation.
class EngrewApp extends ConsumerWidget {
  const EngrewApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: EngrewTheme.light(locale: locale),
      darkTheme: EngrewTheme.dark(locale: locale),
    );
  }
}
