import 'package:engrew_mob_app/app.dart';
import 'package:engrew_mob_app/core/config/app_environment.dart';
import 'package:engrew_mob_app/core/providers/core_providers.dart';
import 'package:engrew_mob_app/core/storage/preferences_store.dart';
import 'package:engrew_mob_app/core/storage/secure_token_store.dart';
import 'package:engrew_mob_app/core/utils/israel_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    IsraelTime.ensureInitialized();
  });

  testWidgets(
    'EngrewApp renders and switches locale between EN, HE (RTL), and AR (RTL)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appEnvironmentProvider.overrideWithValue(AppEnvironment.dev),
            preferencesStoreProvider.overrideWithValue(PreferencesStore(prefs)),
            secureTokenStoreProvider.overrideWithValue(SecureTokenStore()),
          ],
          child: const EngrewApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Engrew'), findsOneWidget);
      expect(find.text('Phase 1 Foundation Ready'), findsOneWidget);

      await tester.tap(find.text('עברית'));
      await tester.pumpAndSettle();
      expect(find.text('תשתית שלב 1 מוכנה'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('תשתית שלב 1 מוכנה'))),
        TextDirection.rtl,
      );

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('تأسيس المرحلة الأولى جاهز'), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.text('تأسيس المرحلة الأولى جاهز')),
        ),
        TextDirection.rtl,
      );
    },
  );
}
