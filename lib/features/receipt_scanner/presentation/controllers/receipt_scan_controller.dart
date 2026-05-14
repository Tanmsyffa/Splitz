import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/core/services/ocr_service.dart';
import 'package:splitz/features/receipt_scanner/domain/entities/receipt_item.dart';
import 'package:splitz/features/receipt_scanner/domain/services/gemini_receipt_service.dart';
import 'package:splitz/features/receipt_scanner/domain/services/receipt_text_parser.dart';
import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_state.dart';

final ocrServiceProvider = Provider<OcrService>((ref) {
  final service = OcrService();
  ref.onDispose(service.dispose);
  return service;
});

final geminiReceiptServiceProvider = Provider<GeminiReceiptService>((ref) {
  return GeminiReceiptService();
});

final receiptScanControllerProvider =
    NotifierProvider<ReceiptScanController, ReceiptScanState>(
      ReceiptScanController.new,
    );

class ReceiptScanController extends Notifier<ReceiptScanState> {
  @override
  ReceiptScanState build() => const ReceiptScanState.initial();

  void setTitle(String title) {
    state = state.copyWith(title: title);
  }

  Future<void> processCapturedImage(String imagePath) async {
    state = state.copyWith(
      isProcessing: true,
      imagePath: imagePath,
      clearError: true,
    );

    try {
      final ocrService = ref.read(ocrServiceProvider);
      final imageFile = File(imagePath);
      final raw = await ocrService.recognizeFromFile(imageFile);
      var items = ReceiptTextParser.parseItems(raw);
      var tax = ReceiptTextParser.parseSummaryAmount(raw, 'tax');
      var service = ReceiptTextParser.parseSummaryAmount(raw, 'service');
      var discount = ReceiptTextParser.parseSummaryAmount(raw, 'discount');
      final imageBase64 = await _safeImageBase64(imageFile);

      final aiResult = await ref
          .read(geminiReceiptServiceProvider)
          .parseReceiptText(
            raw,
            imageBase64: imageBase64,
            imageMimeType: _mimeTypeForPath(imagePath),
          );
      if (aiResult != null) {
        items = _mapAiItems(aiResult.items);
        tax = aiResult.tax;
        service = aiResult.service;
        discount = aiResult.discount;
      }

      state = state.copyWith(
        rawText: raw,
        items: items,
        taxAmount: tax,
        serviceAmount: service,
        discountAmount: discount,
        isProcessing: false,
      );
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Gagal membaca struk. Coba ambil foto lebih jelas.',
      );
    }
  }

  void updateItem({
    required String itemId,
    required String name,
    required int price,
  }) {
    final updated = state.items.map((item) {
      if (item.id != itemId) return item;
      return item.copyWith(name: name, price: price);
    }).toList();
    state = state.copyWith(items: updated);
  }

  void setTaxAmount(int value) => state = state.copyWith(taxAmount: value);
  void setServiceAmount(int value) =>
      state = state.copyWith(serviceAmount: value);
  void setDiscountAmount(int value) =>
      state = state.copyWith(discountAmount: value);

  void setManualItems({
    required List<ReceiptItem> items,
    required int tax,
    required int service,
    required int discount,
  }) {
    state = state.copyWith(
      items: items,
      taxAmount: tax,
      serviceAmount: service,
      discountAmount: discount,
      rawText: 'Manual Entry',
    );
  }

  List<ReceiptItem> _mapAiItems(List<GeminiReceiptItem> items) {
    return [
      for (var index = 0; index < items.length; index += 1)
        ReceiptItem(
          id: 'ai_${index + 1}',
          name: items[index].quantity > 1
              ? '${items[index].name} (x${items[index].quantity})'
              : items[index].name,
          price: items[index].totalPrice,
        ),
    ];
  }

  Future<String?> _safeImageBase64(File file) async {
    const maxBinaryBytes = 14 * 1024 * 1024;
    if (await file.length() > maxBinaryBytes) return null;
    return base64Encode(await file.readAsBytes());
  }

  String _mimeTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
