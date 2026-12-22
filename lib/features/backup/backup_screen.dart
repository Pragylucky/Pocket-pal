import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_backup.dart';
import '../../design/theme_spec.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final source = await LedgerBackup.exportJson();
      final saved = await FilePicker.saveFile(
        fileName: 'pocket-pal-backup.json',
        mimeType: 'application/json',
        bytes: Uint8List.fromList(utf8.encode(source)),
      );
      if (mounted && saved != null) {
        _message('Backup saved. Keep the file private.');
      }
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException ? error.message : 'Could not create backup.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      final length = file.lengthSync() ?? await file.length();
      if (length != null && length > LedgerBackup.maxBytes) {
        throw const FormatException('Backup exceeds the 20 MB limit.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > LedgerBackup.maxBytes) {
        throw const FormatException('Backup exceeds the 20 MB limit.');
      }
      final source = utf8.decode(bytes);
      final summary = LedgerBackup.inspect(source);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace local data?'),
          content: Text(
            'This backup has ${summary.expenses} expenses, ${summary.income} income entries, and ${summary.splits} split bills. Restoring it replaces everything currently on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore backup'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await LedgerBackup.restoreJson(source);
      await PocketThemeStore.instance.load();
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException
              ? error.message
              : 'Could not restore backup. Your current data was kept.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your data')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Icon(Icons.lock_outline_rounded, size: 48),
          const SizedBox(height: 18),
          const Text(
            'Your money story stays yours.',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pocket Pal stores entries on this device. Save a backup before changing phones or reinstalling the app.',
          ),
          const SizedBox(height: 26),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.save_alt_rounded),
            label: const Text('Save backup file'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.settings_backup_restore_rounded),
            label: const Text('Restore from file'),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: LinearProgressIndicator(),
            ),
          const SizedBox(height: 26),
          const Text(
            'A backup contains your spending, income, friends, groups, splits, ratings, budgets, and settings. It is a plain JSON file without encryption. Store it somewhere private; importing a backup replaces the data on this device.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ],
      ),
    ),
  );
}
