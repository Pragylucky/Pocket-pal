/// Money is stored as integer paise. This parser avoids floating point rounding.
int? parsePaise(String input) {
  final raw = input.trim();
  if (raw.contains(',') &&
      !RegExp(
        r'^(?:[0-9]{1,2}(?:,[0-9]{2})*|[0-9]{1,3}(?:,[0-9]{3})*),[0-9]{3}(?:[.][0-9]{1,2})?$',
      ).hasMatch(raw)) {
    return null;
  }
  final value = raw.replaceAll(',', '');
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(value);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!);
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  final paise = rupees * 100 + (fraction.isEmpty ? 0 : int.parse(fraction));
  return paise > 0 ? paise : null;
}

String formatPaise(int paise) {
  final whole = paise ~/ 100;
  final fraction = paise.abs() % 100;
  final digits = whole.abs().toString();
  var grouped = digits;
  if (digits.length > 3) {
    final tail = digits.substring(digits.length - 3);
    var head = digits.substring(0, digits.length - 3);
    final pairs = <String>[];
    while (head.length > 2) {
      pairs.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    pairs.insert(0, head);
    grouped = '${pairs.join(',')},$tail';
  }
  return '${paise < 0 ? '-' : ''}₹$grouped'
      '${fraction == 0 ? '' : '.${fraction.toString().padLeft(2, '0')}'}';
}

/// Extracts labelled rupee amounts from explicitly pasted payment text.
/// Multiple amounts require a user choice; no payment status is inferred.
List<int> receiptAmounts(String text) {
  if (text.length > 16000) return const [];
  final pattern = RegExp(
    r'(?:₹|\b(?:INR|Rs\.?))\s*([0-9]+(?:,[0-9]+)*(?:\.[0-9]+)?)(?![0-9.,]*[0-9])',
    caseSensitive: false,
  );
  return {
    for (final match in pattern.allMatches(text))
      ?parsePaise(match.group(1)!),
  }.toList();
}
