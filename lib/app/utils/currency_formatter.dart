import 'package:intl/intl.dart';

final NumberFormat rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Parses a string into an integer by stripping all non-digit characters.
/// Returns 0 if the string contains no digits.
int parseIntFromText(String value) {
  final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(cleaned) ?? 0;
}
