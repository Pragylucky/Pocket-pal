/// Allocates every paise. The earliest participants receive any remainder.
/// Keep participant order stable when editing a bill.
Map<String, int> equalShares(int totalPaise, List<String> participantIds) {
  if (totalPaise <= 0 || participantIds.isEmpty) {
    throw ArgumentError('A split needs a positive bill and participants');
  }
  if (participantIds.any((id) => id.trim().isEmpty) ||
      participantIds.toSet().length != participantIds.length) {
    throw ArgumentError('Participant IDs must be unique and nonempty');
  }
  final base = totalPaise ~/ participantIds.length;
  final extra = totalPaise % participantIds.length;
  return {
    for (var i = 0; i < participantIds.length; i++)
      participantIds[i]: base + (i < extra ? 1 : 0),
  };
}

void validateShares({
  required int totalPaise,
  required String payerId,
  required Map<String, int> shares,
}) {
  if (totalPaise <= 0 || shares.isEmpty || !shares.containsKey('self')) {
    throw ArgumentError('A split must include your own share');
  }
  if (!shares.containsKey(payerId)) {
    throw ArgumentError('The payer must be a participant');
  }
  if (shares.keys.any((id) => id.trim().isEmpty) ||
      shares.values.any((amount) => amount < 0)) {
    throw ArgumentError('Invalid participant or share');
  }
  final allocated = shares.values.fold<int>(0, (sum, value) => sum + value);
  if (allocated != totalPaise) {
    throw ArgumentError('Shares must add up to the exact bill in paise');
  }
}
