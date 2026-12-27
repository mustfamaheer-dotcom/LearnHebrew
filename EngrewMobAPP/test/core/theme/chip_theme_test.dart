import 'package:engrew_mob_app/core/theme/engrew_colors.dart';
import 'package:engrew_mob_app/core/theme/engrew_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Color? textColorFor(WidgetTester tester, String label) {
    final textElement = tester.element(find.text(label));
    return DefaultTextStyle.of(textElement).style.color;
  }

  testWidgets(
    'Light Mode ChoiceChip has high-contrast selected & unselected text',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: EngrewTheme.light(locale: const Locale('en')),
          home: Scaffold(
            body: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: true,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Text('Scheduled'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(textColorFor(tester, 'All'), Colors.white);
      expect(textColorFor(tester, 'Scheduled'), EngrewColors.teal950);
    },
  );

  testWidgets(
    'Dark Mode ChoiceChip has high-contrast selected & unselected text',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: EngrewTheme.dark(locale: const Locale('en')),
          home: Scaffold(
            body: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: true,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Text('Scheduled'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(textColorFor(tester, 'All'), Colors.white);
      expect(textColorFor(tester, 'Scheduled'), EngrewColors.slate100);
    },
  );
}
