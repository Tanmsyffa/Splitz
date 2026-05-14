import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/features/receipt_scanner/domain/entities/receipt_item.dart';

class ReceiptTextParser {
  const ReceiptTextParser._();

  static final RegExp _moneyPattern = RegExp(
    r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})(?:\s*[a-zA-Z*#])?$',
    caseSensitive: false,
  );
  static final RegExp _inlineItemPattern = RegExp(
    r'^(.+?)\s+(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})(?:\s*[a-zA-Z*#])?$',
    caseSensitive: false,
  );
  static final RegExp _quantityPricePattern = RegExp(
    r'^\s*(\d+)\s*x?\s*@?\s*(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})\s+(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})\s*$',
    caseSensitive: false,
  );

  static List<ReceiptItem> parseItems(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final results = <ReceiptItem>[];
    final nameBuffer = <String>[];
    var counter = 0;
    var hasReachedItemSection = false;

    void addItem(String name, int amount, {int quantity = 1}) {
      final cleanName = _cleanItemName(name);
      if (!_isValidItemName(cleanName) || amount <= 0) return;

      counter += 1;
      results.add(
        ReceiptItem(
          id: 'itm_$counter',
          name: quantity > 1 ? '$cleanName (x$quantity)' : cleanName,
          price: amount,
        ),
      );
    }

    for (final line in lines) {
      if (_isSeparator(line)) {
        hasReachedItemSection = true;
        nameBuffer.clear();
        continue;
      }

      final lower = line.toLowerCase();
      if (_isSummaryLine(lower)) {
        nameBuffer.clear();
        continue;
      }

      final quantityMatch = _quantityPricePattern.firstMatch(line);
      if (quantityMatch != null) {
        final name = _bufferedName(nameBuffer);
        final quantity = int.tryParse(quantityMatch.group(1) ?? '1') ?? 1;
        final amount = parseIntFromText(quantityMatch.group(3) ?? '0');
        addItem(name, amount, quantity: quantity);
        hasReachedItemSection = true;
        nameBuffer.clear();
        continue;
      }

      if (_isHeaderOrNoiseLine(line)) {
        nameBuffer.clear();
        continue;
      }

      final inlineMatch = _inlineItemPattern.firstMatch(line);
      if (inlineMatch != null) {
        final name = inlineMatch.group(1) ?? '';
        final amount = parseIntFromText(inlineMatch.group(2) ?? '0');
        if (_isValidItemName(name)) {
          addItem(name, amount);
          hasReachedItemSection = true;
          nameBuffer.clear();
          continue;
        }
      }

      if (_looksLikeItemName(line, hasReachedItemSection)) {
        nameBuffer.add(_cleanItemName(line));
        if (nameBuffer.length > 3) {
          nameBuffer.removeAt(0);
        }
      }
    }

    return results;
  }

  static int parseSummaryAmount(String rawText, String keyword) {
    final aliases = switch (keyword.toLowerCase()) {
      'tax' => const ['tax', 'pajak', 'ppn', 'pb1'],
      'service' => const ['service', 'svc', 'service charge'],
      'discount' => const ['discount', 'diskon', 'disc'],
      _ => [keyword.toLowerCase()],
    };

    final lines = rawText.split(RegExp(r'\r?\n'));
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (!aliases.any(lower.contains)) continue;
      final matches = _moneyPattern.allMatches(line);
      if (matches.isNotEmpty) {
        return parseIntFromText(matches.last.group(1) ?? '0');
      }
    }
    return 0;
  }

  static String _bufferedName(List<String> buffer) {
    if (buffer.isEmpty) return '';
    return buffer.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _isSeparator(String line) {
    final cleaned = line.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.length < 5) return false;
    final separatorChars = RegExp(r'^[\-=_.]+$');
    return separatorChars.hasMatch(cleaned);
  }

  static bool _isSummaryLine(String lower) {
    const keywords = [
      'total',
      'subtotal',
      'sub total',
      'tax',
      'pajak',
      'ppn',
      'pb1',
      'service',
      'discount',
      'diskon',
      'tunai',
      'cash',
      'kembali',
      'change',
      'debit',
      'credit',
      'qris',
      'payment',
      'balance',
    ];
    return keywords.any(lower.contains);
  }

  static bool _isHeaderOrNoiseLine(String line) {
    final lower = line.toLowerCase();
    if (_isDateLine(lower) || _isTimeLine(lower)) return true;
    if (_isPhoneLikeLine(line)) return true;

    const headerKeywords = [
      'this is not a receipt',
      'receipt',
      'invoice',
      'bill name',
      'collected by',
      'cashier',
      'kasir',
      'table',
      'guest',
      'customer',
      'order',
      'merchant',
    ];
    if (headerKeywords.any(lower.contains)) return true;

    const addressKeywords = [
      'jalan',
      'jl.',
      'jl ',
      'no.',
      ' no ',
      'kota',
      'jakarta',
      'pusat',
      'selatan',
      'utara',
      'barat',
      'timur',
      'rooftop',
      'lantai',
      'lt ',
    ];
    if (addressKeywords.any(lower.contains)) return true;

    return false;
  }

  static bool _isDateLine(String lower) {
    final monthDate = RegExp(
      r'\b\d{1,2}\s*(jan|feb|mar|apr|mei|may|jun|jul|aug|ags|sep|oct|okt|nov|dec|des)\w*\s*\d{2,4}\b',
      caseSensitive: false,
    );
    final numericDate = RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b');
    return monthDate.hasMatch(lower) || numericDate.hasMatch(lower);
  }

  static bool _isTimeLine(String lower) {
    return RegExp(r'^\s*\d{1,2}:\d{2}(?::\d{2})?\s*$').hasMatch(lower);
  }

  static bool _isPhoneLikeLine(String line) {
    final digits = line.replaceAll(RegExp(r'[^0-9]'), '');
    final letters = line.replaceAll(RegExp(r'[^a-zA-Z]'), '');
    return digits.length >= 8 && letters.length <= 3;
  }

  static bool _looksLikeItemName(String line, bool hasReachedItemSection) {
    final clean = _cleanItemName(line);
    if (!_isValidItemName(clean)) return false;
    if (_moneyPattern.hasMatch(clean)) return false;
    if (!hasReachedItemSection && clean.length < 4) return false;
    return true;
  }

  static bool _isValidItemName(String value) {
    final clean = _cleanItemName(value);
    if (clean.length < 2) return false;
    if (!RegExp(r'[a-zA-Z]').hasMatch(clean)) return false;
    if (_isHeaderOrNoiseLine(clean)) return false;
    if (_isSummaryLine(clean.toLowerCase())) return false;
    return true;
  }

  static String _cleanItemName(String value) {
    return value
        .replaceFirst(RegExp(r'^\d+[\.)]\s*'), '')
        .replaceFirst(RegExp(r'^\d+\s*x\s+', caseSensitive: false), '')
        .replaceAll(RegExp(r'[_\-]{2,}'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[,.:;\s]+|[,.:;\s]+$'), '');
  }
}
