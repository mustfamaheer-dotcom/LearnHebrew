import 'package:engrew_mob_app/shared/adaptive/adaptive_shell_scaffold.dart';
import 'package:engrew_mob_app/shared/adaptive/liquid_glass_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const destinations = [
    ShellDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    ShellDestination(
      label: 'Lessons',
      icon: Icons.calendar_today_outlined,
      selectedIcon: Icons.calendar_today_rounded,
    ),
    ShellDestination(
      label: 'Shorts',
      icon: Icons.play_circle_outline,
      selectedIcon: Icons.play_circle_rounded,
    ),
    ShellDestination(
      label: 'Practice',
      icon: Icons.extension_outlined,
      selectedIcon: Icons.extension_rounded,
    ),
    ShellDestination(
      label: 'Hub',
      icon: Icons.person_outline,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  Widget buildHarness({
    required int currentIndex,
    required ValueChanged<int> onSelected,
    TextDirection direction = TextDirection.ltr,
    Brightness brightness = Brightness.dark,
  }) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness, useMaterial3: true),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 24),
            child: LiquidGlassTabBar(
              currentIndex: currentIndex,
              destinations: destinations,
              onSelected: onSelected,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('tapping a destination selects that tab', (tester) async {
    int? selected;
    await tester.pumpWidget(
      buildHarness(currentIndex: 0, onSelected: (i) => selected = i),
    );

    await tester.tap(find.text('Shorts'));
    await tester.pumpAndSettle();

    expect(selected, 2);
  });

  testWidgets('horizontal swipe drags the glass lens to a new tab (LTR)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int selected = 0;
    await tester.pumpWidget(
      buildHarness(currentIndex: selected, onSelected: (i) => selected = i),
    );

    final barRect = tester.getRect(find.byType(LiquidGlassTabBar));
    final start = Offset(barRect.left + 40, barRect.center.dy);
    await tester.dragFrom(start, const Offset(290, 0));
    await tester.pumpAndSettle();

    expect(selected, 4);
  });

  testWidgets('horizontal swipe maps naturally in RTL (Arabic/Hebrew)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int selected = 0;
    await tester.pumpWidget(
      buildHarness(
        currentIndex: selected,
        onSelected: (i) => selected = i,
        direction: TextDirection.rtl,
      ),
    );

    final barRect = tester.getRect(find.byType(LiquidGlassTabBar));
    // In RTL, index 0 is on the far right, so swiping left selects higher indices.
    final start = Offset(barRect.right - 40, barRect.center.dy);
    await tester.dragFrom(start, const Offset(-290, 0));
    await tester.pumpAndSettle();

    expect(selected, 4);
  });

  testWidgets(
    'renders translucent Liquid Glass pill in Light Mode and handles tap',
    (tester) async {
      int? selected;
      await tester.pumpWidget(
        buildHarness(
          currentIndex: 0,
          onSelected: (i) => selected = i,
          brightness: Brightness.light,
        ),
      );

      expect(find.byType(BackdropFilter), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      expect(selected, 3);
    },
  );

  testWidgets('renders translucent Liquid Glass pill in Light Mode and handles tap', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      buildHarness(
        currentIndex: 0,
        onSelected: (i) => selected = i,
        brightness: Brightness.light,
      ),
    );

    expect(find.byType(BackdropFilter), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();

    expect(selected, 3);
  });
}
