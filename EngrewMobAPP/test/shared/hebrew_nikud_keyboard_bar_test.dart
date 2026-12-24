import 'package:engrew_mob_app/shared/inputs/hebrew_nikud_keyboard_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HebrewNikudKeyboardBar inserts Nikud and switches to letters', (
    tester,
  ) async {
    final ctrl = TextEditingController(text: 'ש');
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HebrewNikudKeyboardBar(controller: ctrl)),
      ),
    );

    await tester.tap(find.text('◌ָ'));
    await tester.pump();
    expect(ctrl.text, 'ש\u05B8');

    await tester.tap(find.text('א–ת'));
    await tester.pump();
    expect(find.text('א'), findsOneWidget);
  });
}
