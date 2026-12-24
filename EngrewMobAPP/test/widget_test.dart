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
    'EngrewApp plays 3s splash intro then opens non-scrollable LoginScreen',
    (tester) async {
      // Test against an iPhone 15-like logical viewport
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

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

      // Splash plays at launch
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('1-on-1 Live Language Academy'), findsOneWidget);

      // Advance past 3-second intro into non-scrollable LoginScreen
      await tester.pump(const Duration(milliseconds: 2700));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Take Placement Test'), findsOneWidget);

      // Verify zero SingleChildScrollView inside LoginScreen
      expect(find.byType(SingleChildScrollView), findsNothing);

      // Cycle EN -> HE (RTL)
      await tester.tap(find.text('EN'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('התחל מבחן התאמה'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('התחל מבחן התאמה'))),
        TextDirection.rtl,
      );
    },
  );
}
