import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';

/// Custom collapsible Hebrew Alphabet (27 chars incl. Sofit) + 14 Nikud
/// vowel diacritic accessory toolbar docked above the keyboard for Teachers
/// authoring `StructuredNotes` (`S37`) or custom Hebrew games (`S40`).
class HebrewNikudKeyboardBar extends StatefulWidget {
  const HebrewNikudKeyboardBar({super.key, required this.controller});

  final TextEditingController controller;

  static const List<({String mark, String label})> nikudMarks = [
    (mark: '\u05B7', label: '◌ַ'), // Patah
    (mark: '\u05B8', label: '◌ָ'), // Qamats
    (mark: '\u05B4', label: '◌ִ'), // Hiriq
    (mark: '\u05B5', label: '◌ֵ'), // Tsere
    (mark: '\u05B6', label: '◌ֶ'), // Segol
    (mark: '\u05B9', label: '◌ֹ'), // Holam
    (mark: '\u05BB', label: '◌ֻ'), // Qubuts
    (mark: '\u05B0', label: '◌ְ'), // Sheva
    (mark: '\u05BC', label: '◌ּ'), // Dagesh
    (mark: '\u05C1', label: '◌ׁ'), // Shin dot
    (mark: '\u05C2', label: '◌ׂ'), // Sin dot
    (mark: '\u05B2', label: '◌ֲ'), // Hataf Patah
    (mark: '\u05B3', label: '◌ֳ'), // Hataf Qamats
    (mark: '\u05B1', label: '◌ֱ'), // Hataf Segol
  ];

  static const List<String> hebrewLetters = [
    'א', 'ב', 'ג', 'ד', 'ה', 'ו', 'ז', 'ח', 'ט', 'י', 'כ', 'ך', 'ל', 'מ', //
    'ם', 'נ', 'ן', 'ס', 'ע', 'פ', 'ף', 'צ', 'ץ', 'ק', 'ר', 'ש', 'ת',
  ];

  @override
  State<HebrewNikudKeyboardBar> createState() => _HebrewNikudKeyboardBarState();
}

class _HebrewNikudKeyboardBarState extends State<HebrewNikudKeyboardBar> {
  bool _showLetters = false;

  void _insert(String text) {
    HapticFeedback.selectionClick();
    final ctrl = widget.controller;
    final sel = ctrl.selection;
    final value = ctrl.text;
    final start = sel.isValid ? sel.start : value.length;
    final end = sel.isValid ? sel.end : value.length;
    final updated = value.replaceRange(start, end, text);
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: EngrewSpacing.sm,
        vertical: EngrewSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isDark ? EngrewColors.slate900 : EngrewColors.teal50,
        border: Border(
          top: BorderSide(
            color: isDark ? EngrewColors.slate800 : EngrewColors.teal200,
          ),
        ),
      ),
      child: Row(
        children: [
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: EngrewColors.teal600,
            ),
            onPressed: () => setState(() => _showLetters = !_showLetters),
            child: Text(_showLetters ? 'נִקּוּד' : 'א–ת'),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _showLetters
                    ? [
                        for (final ch in HebrewNikudKeyboardBar.hebrewLetters)
                          _KeyChip(label: ch, onTap: () => _insert(ch)),
                      ]
                    : [
                        for (final n in HebrewNikudKeyboardBar.nikudMarks)
                          _KeyChip(
                            label: n.label,
                            onTap: () => _insert(n.mark),
                          ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyChip extends StatelessWidget {
  const _KeyChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(EngrewRadii.sm),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(EngrewRadii.sm),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
