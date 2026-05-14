import 'dart:convert';
import 'dart:developer' as developer;

import 'package:splitz/core/services/supabase_service.dart';

class GeminiReceiptParseResult {
  const GeminiReceiptParseResult({
    required this.merchantName,
    required this.items,
    required this.tax,
    required this.service,
    required this.discount,
    required this.subtotal,
    required this.grandTotal,
    required this.confidence,
  });

  final String merchantName;
  final List<GeminiReceiptItem> items;
  final int tax;
  final int service;
  final int discount;
  final int subtotal;
  final int grandTotal;
  final double confidence;

  factory GeminiReceiptParseResult.fromJson(Map<String, dynamic> json) {
    final items = _asList(json['items'])
        .map((item) => GeminiReceiptItem.fromJson(_asMap(item)))
        .where((item) => item.totalPrice > 0 && item.name.trim().length > 1)
        .toList();

    return GeminiReceiptParseResult(
      merchantName: (json['merchant_name'] as String? ?? '').trim(),
      items: items,
      tax: _asInt(json['tax']),
      service: _asInt(json['service']),
      discount: _asInt(json['discount']),
      subtotal: _asInt(json['subtotal']),
      grandTotal: _asInt(json['grand_total']),
      confidence: _asDouble(json['confidence']),
    );
  }
}

class GeminiReceiptItem {
  const GeminiReceiptItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  final String name;
  final int quantity;
  final int unitPrice;
  final int totalPrice;

  factory GeminiReceiptItem.fromJson(Map<String, dynamic> json) {
    final quantity = _asInt(json['quantity']);
    final unitPrice = _asInt(json['unit_price']);
    var totalPrice = _asInt(json['total_price']);
    final safeQuantity = quantity <= 0 ? 1 : quantity;

    if (totalPrice <= 0 && unitPrice > 0) {
      totalPrice = unitPrice * safeQuantity;
    }

    return GeminiReceiptItem(
      name: (json['name'] as String? ?? '').trim(),
      quantity: safeQuantity,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
    );
  }
}

class GeminiReceiptService {
  final _client = SupabaseService.client;

  Future<GeminiReceiptParseResult?> parseReceiptText(
    String rawText, {
    String? imageBase64,
    String? imageMimeType,
  }) async {
    final text = rawText.trim();
    final imagePayload = imageBase64?.trim();
    if (text.length < 8 && (imagePayload == null || imagePayload.isEmpty)) {
      return null;
    }

    try {
      final response = await _client.functions.invoke(
        'parse-receipt-gemini',
        body: {
          'rawText': text,
          if (imagePayload != null && imagePayload.isNotEmpty)
            'imageBase64': imagePayload,
          if (imageMimeType != null && imageMimeType.isNotEmpty)
            'imageMimeType': imageMimeType,
        },
      );
      final data = _asMap(response.data);
      if (data['ok'] != true) return null;

      final receipt = _asMap(data['receipt']);
      final result = GeminiReceiptParseResult.fromJson(receipt);
      if (result.items.isEmpty) return null;

      return result;
    } catch (error, stackTrace) {
      developer.log(
        'Gemini receipt parsing failed',
        name: 'GeminiReceiptService',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  if (value is String && value.trim().isNotEmpty) {
    final decoded = jsonDecode(value);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  }
  return <String, dynamic>{};
}

List<Object?> _asList(Object? value) {
  if (value is List) return value;
  return const <Object?>[];
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  final parsed = int.tryParse(
    value.toString().replaceAll(RegExp(r'[^0-9-]'), ''),
  );
  if (parsed == null || parsed < 0) return 0;
  return parsed;
}

double _asDouble(Object? value) {
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  if (parsed == null) return 0;
  return parsed.clamp(0, 1).toDouble();
}
