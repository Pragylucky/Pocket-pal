import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_backup.dart';
import '../../data/csv_import.dart';
import '../../data/csv_report.dart';
import '../../data/money.dart';
import '../../design/theme_spec.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _exportCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final source = await CsvReport.export();
      final saved = await FilePicker.saveFile(
        fileName: 'pocket-pal-spending-report.csv',
        mimeType: 'text/csv',
        bytes: Uint8List.fromList(utf8.encode(source)),
      );
      if (mounted && saved != null) {
        _message('CSV report saved. Keep it private.');
      }
    } catch (_) {
      if (mounted) _message('Could not export the CSV report.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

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
            'This backup has ${summary.expenses} expenses, ${summary.income} income entries, ${summary.splits} shared bills, ${summary.groups} groups, ${summary.categoryLimits} category limits and ${summary.goals} savings goals. Restoring replaces the current Pocket Pal ledger and settings.',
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

  Future<void> _importCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (file == null) return;
      final length = file.lengthSync() ?? await file.length();
      if (length != null && length > CsvImport.maxBytes) {
        throw const FormatException('Use a CSV smaller than 1 MB.');
      }
      final plan = await CsvImport.preview(
        utf8.decode(await file.readAsBytes()),
      );
      if (!mounted) return;
      if (plan.entries.isEmpty) {
        _message('All ${plan.skipped} rows match existing entries.');
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('Add ${plan.entries.length} entries?'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${plan.skipped} identical rows skipped. Dates, amounts, kinds, categories, methods and notes must all match.',
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: plan.entries.length,
                    itemBuilder: (_, i) {
                      final row = plan.entries[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${row.kind == "income" ? "+" : "−"}${formatPaise(row.amount)} · ${row.category ?? "Income"}',
                        ),
                        subtitle: Text(
                          '${row.date} · ${row.method} ${row.note}',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await plan.save();
      if (!mounted) return;
      _message('Added ${plan.entries.length} entries.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException
              ? error.message
              : 'Could not import this CSV.',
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
            'Your local ledger',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pocket Pal saves entries on this device. Export a backup before changing phones or reinstalling. Your device may have its own backup settings.',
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
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _importCsv,
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Import CSV'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _exportCsv,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Export spending report (CSV)'),
          ),
          const Text(
            'Includes individual spending, income, your share of splits and reflections. Use JSON for restoring the full ledger.',
          ),
          const ExpansionTile(
            title: Text('CSV format'),
            children: [
              SelectableText(
                'Header\n${CsvImport.template}\n\nExample rows\n2026-01-12,expense,45.50,food,UPI,Chai\n2026-01-12,income,500,,Cash,Allowance',
              ),
              SizedBox(height: 10),
              Text(
                'Use positive rupee amounts and one row per entry. Methods are UPI, Cash, Card or Other. Leave the category blank for income. Expense categories are food, mess, travel, study, hostel, fees, shopping, bills and other. Use distinct notes for identical purchases. Limit 1 MB and 5,000 rows.',
              ),
            ],
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: LinearProgressIndicator(),
            ),
          const SizedBox(height: 26),
          const Text(
            'A backup contains your spending, income, friends, groups, splits, ratings, budgets, goals, and settings. It is a plain JSON file without encryption. Store it somewhere private. Restoring a backup replaces your local ledger.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ],
      ),
    ),
  );
}
