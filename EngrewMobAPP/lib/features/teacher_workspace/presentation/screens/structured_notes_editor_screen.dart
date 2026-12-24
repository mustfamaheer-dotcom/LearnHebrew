import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/api_error_parser.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/inputs/hebrew_nikud_keyboard_bar.dart';
import '../../../../shared/widgets/engrew_button.dart';

/// Teacher Structured Notes Editor (`S37`) with docked
/// [HebrewNikudKeyboardBar] saving JSON compatible with web
/// `StructuredNotesViewer.tsx`.
class StructuredNotesEditorScreen extends ConsumerStatefulWidget {
  const StructuredNotesEditorScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<StructuredNotesEditorScreen> createState() =>
      _StructuredNotesEditorScreenState();
}

class _StructuredNotesEditorScreenState
    extends ConsumerState<StructuredNotesEditorScreen> {
  final _summaryCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final payloadJson = jsonEncode({
        'summary': _summaryCtrl.text.trim(),
        'vocabulary': const <Map<String, dynamic>>[],
        'highlights': const <Map<String, dynamic>>[],
        'audioClips': const <Map<String, dynamic>>[],
      });
      await ref
          .read(dioProvider)
          .patch<Map<String, dynamic>>(
            ApiEndpoints.lessonById(widget.lessonId),
            data: {'teacherNotes': payloadJson},
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Structured notes saved.')),
        );
        context.pop();
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiErrorParser.fromDioException(e).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Structured Lesson Notes')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(EngrewSpacing.lg),
              children: [
                TextField(
                  controller: _summaryCtrl,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Lesson Summary & Hebrew / Nikud Notes',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                EngrewButton(
                  label: l10n.save,
                  icon: Icons.save_outlined,
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: HebrewNikudKeyboardBar(controller: _summaryCtrl),
          ),
        ],
      ),
    );
  }
}
