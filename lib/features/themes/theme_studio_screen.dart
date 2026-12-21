import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/theme_spec.dart';

class ThemeStudioScreen extends StatefulWidget {
  const ThemeStudioScreen({super.key});

  @override
  State<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends State<ThemeStudioScreen> {
  final store = PocketThemeStore.instance;
  bool _busy = false;
  late PocketThemeSpec _draft;

  @override
  void initState() {
    super.initState();
    _draft = store.active.value;
  }

  Future<void> _apply(PocketThemeSpec spec) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await store.save(spec);
      if (mounted) setState(() => _draft = store.active.value);
      HapticFeedback.selectionClick();
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException ? error.message : 'Could not save theme.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _preview(PocketThemeSpec spec) {
    setState(() => _draft = spec);
    store.active.value = spec;
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _importFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      final length = file.lengthSync() ?? await file.length();
      if (length != null && length > 8192) {
        throw const FormatException('Theme file is too large.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > 8192) {
        throw const FormatException('Theme file is too large.');
      }
      await _apply(PocketThemeSpec.fromJsonString(utf8.decode(bytes)));
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException
              ? error.message
              : 'Could not open theme file.',
        );
      }
    }
  }

  Future<void> _exportFile() async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(_draft.toPrettyJson()));
      final saved = await FilePicker.saveFile(
        fileName: 'pocket-pal-theme.json',
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (mounted && saved != null) _message('Theme JSON saved.');
    } catch (_) {
      if (mounted) _message('Could not save theme file.');
    }
  }

  Future<void> _editJson() async {
    final controller = TextEditingController(text: _draft.toPrettyJson());
    final imported = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit theme JSON'),
        content: SizedBox(
          width: 500,
          child: TextField(
            controller: controller,
            maxLines: 14,
            maxLength: 8192,
            autocorrect: false,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (imported == null) return;
    try {
      await _apply(PocketThemeSpec.fromJsonString(imported));
    } catch (error) {
      if (mounted) {
        _message(error is FormatException ? error.message : 'Invalid JSON.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _draft;
    final textColor = spec.ink;
    return Scaffold(
      appBar: AppBar(title: const Text('Theme studio')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(
              'MAKE IT YOURS',
              style: TextStyle(
                color: spec.accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your pocket, your style.',
              style: TextStyle(
                color: textColor,
                fontSize: 29,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Themes stay on your device. Share only the JSON you choose to export.',
              style: TextStyle(color: spec.muted, fontSize: 13),
            ),
            const SizedBox(height: 22),
            Container(
              padding: EdgeInsets.all(20 * spec.spacingDensity),
              decoration: BoxDecoration(
                color: spec.surface,
                borderRadius: BorderRadius.circular(spec.cornerRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: spec.soft,
                      borderRadius: BorderRadius.circular(
                        spec.cornerRadius / 2,
                      ),
                    ),
                    child: Text(
                      '✦',
                      style: TextStyle(color: spec.accent, fontSize: 25),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A little room for joy.',
                    style: TextStyle(
                      color: spec.ink,
                      fontSize: 21 * spec.fontScale,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Previewing ${spec.name}',
                    style: TextStyle(
                      color: spec.muted,
                      fontSize: 13 * spec.fontScale,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: spec.accent,
                      borderRadius: BorderRadius.circular(
                        spec.cornerRadius / 2,
                      ),
                    ),
                    child: Text(
                      'Add expense  +',
                      style: TextStyle(
                        color: spec.isDark
                            ? const Color(0xFF211B29)
                            : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'PRESETS',
              style: TextStyle(
                color: spec.accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in PocketThemeSpec.presets)
                  ChoiceChip(
                    label: Text(preset.name),
                    selected: spec.name == preset.name,
                    onSelected: (_) => _apply(preset),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _slider(
              'Font size',
              spec.fontScale,
              .85,
              1.3,
              (value) => spec.copyWith(fontScale: value),
            ),
            _slider(
              'Corner roundness',
              spec.cornerRadius,
              8,
              32,
              (value) => spec.copyWith(cornerRadius: value),
            ),
            _slider(
              'Spacing',
              spec.spacingDensity,
              .8,
              1.2,
              (value) => spec.copyWith(spacingDensity: value),
            ),
            _slider(
              'Motion intensity',
              spec.motionScale,
              0,
              1,
              (value) => spec.copyWith(motionScale: value),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _editJson,
              icon: const Icon(Icons.code_rounded),
              label: const Text('Edit color tokens and JSON'),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _importFile,
                    icon: const Icon(Icons.file_open_rounded),
                    label: const Text('Import JSON'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _exportFile,
                    icon: const Icon(Icons.ios_share_rounded),
                    label: const Text('Export JSON'),
                  ),
                ),
              ],
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    PocketThemeSpec Function(double) update,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      Slider(
        value: value,
        min: min,
        max: max,
        onChanged: (number) => _preview(update(number)),
        onChangeEnd: (number) => _apply(update(number)),
      ),
    ],
  );
}
