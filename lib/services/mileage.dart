// Keep whole readings as integers for existing backups and exports.
num? parseMileage(String input) {
  final text = input.trim();
  if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(text)) return null;
  final value = num.tryParse(text);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}
