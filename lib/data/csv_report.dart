import 'ledger_database.dart';

/// Spreadsheet report of personal spending, including the user's split share.
/// Full-fidelity restoration remains the responsibility of the JSON backup.
class CsvReport {
  static const header =
      'date,kind,personal_amount_inr,bill_total_inr,category,method,note,rating,reason';

  static Future<String> export() async {
    final entries = await LedgerDatabase.instance.activity(limit: -1);
    final output = StringBuffer('$header\r\n');
    for (final entry in entries) {
      final expense = entry.expense;
      final isSplit = expense?.splitBillId != null;
      final row = [
        entry.date.toIso8601String().split('T').first,
        expense == null
            ? 'income'
            : isSplit
            ? 'split'
            : 'expense',
        _rupees(entry.amount),
        isSplit ? _rupees(expense!.amountPaise) : '',
        expense?.categoryId ?? '',
        entry.method,
        _text(entry.note ?? ''),
        expense?.rating ?? '',
        expense?.reasonTag ?? '',
      ].join(',');
      output.write('$row\r\n');
    }
    return output.toString();
  }

  static String _rupees(int paise) =>
      '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';

  // Quotes alone do not prevent spreadsheet formula execution.
  static String _text(String value) {
    final normalized = value.replaceAll(RegExp(r'[\r\n]+'), ' ');
    final safe =
        RegExp(r'^\s*[=+\-@]').hasMatch(normalized) ||
            normalized.startsWith('\t')
        ? "'$normalized"
        : normalized;
    return '"${safe.replaceAll('"', '""')}"';
  }
}
