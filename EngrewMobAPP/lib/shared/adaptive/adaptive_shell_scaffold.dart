import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'liquid_glass_tab_bar.dart';

final class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Dual-platform adaptive navigation scaffold:
/// - **iOS / macOS**: Suspended translucent **WhatsApp / iOS 26 Liquid Glass
///   Swipeable Capsule Island** with draggable prism-refracting lens droplet.
/// - **Android**: Edge-to-edge **Material 3 Expressive `NavigationBar`**.
class AdaptiveShellScaffold extends StatelessWidget {
  const AdaptiveShellScaffold({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onSelected,
    required this.body,
  });

  final int currentIndex;
  final List<ShellDestination> destinations;
  final ValueChanged<int> onSelected;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final isApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    if (!isApple) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (idx) {
            HapticFeedback.selectionClick();
            onSelected(idx);
          },
          destinations: [
            for (final dest in destinations)
              NavigationDestination(
                icon: Icon(dest.icon),
                selectedIcon: Icon(dest.selectedIcon),
                label: dest.label,
              ),
          ],
        ),
      );
    }

    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: body,
      bottomNavigationBar: Padding(
        // Leave top/bottom breathing room so the lifted glass lens droplet
        // can expand smoothly beyond the capsule edges without clipping.
        padding: EdgeInsets.only(
          top: 10,
          bottom: (bottomPadding > 0 ? bottomPadding : 14),
        ),
        child: LiquidGlassTabBar(
          currentIndex: currentIndex,
          destinations: destinations,
          onSelected: onSelected,
        ),
      ),
    );
  }
}
