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
    'EngrewApp opens directly on LoginScreen with Placement Test CTA and switches EN/HE/AR',
    (tester) async {
      SharedPreferences.setMockInitialValues({'engrew_language_pref': 'en'});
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
      await tester.pump(const Duration(milliseconds: 1100));

      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Take Placement Test'), findsOneWidget);

      // Cycle EN -> HE (RTL)
      await tester.tap(find.text('EN'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('התחל מבחן התאמה'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('התחל מבחן התאמה'))),
        TextDirection.rtl,
      );

      // Cycle HE -> AR (RTL)
      await tester.tap(find.text('HE'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('ابدأ اختبار تحديد المستوى'), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.text('ابدأ اختبار تحديد المستوى')),
        ),
        TextDirection.rtl,
      );
    },
  );
}
