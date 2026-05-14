import 'package:splitz/features/receipt_scanner/domain/entities/receipt_item.dart';

class ReceiptScanState {
  const ReceiptScanState({
    required this.title,
    required this.imagePath,
    required this.rawText,
    required this.items,
    required this.taxAmount,
    required this.serviceAmount,
    required this.discountAmount,
    required this.isProcessing,
    required this.errorMessage,
  });

  const ReceiptScanState.initial()
      : title = 'Split Bill Baru',
        imagePath = null,
        rawText = '',
        items = const <ReceiptItem>[],
        taxAmount = 0,
        serviceAmount = 0,
        discountAmount = 0,
        isProcessing = false,
        errorMessage = null;

  final String title;
  final String? imagePath;
  final String rawText;
  final List<ReceiptItem> items;
  final int taxAmount;
  final int serviceAmount;
  final int discountAmount;
  final bool isProcessing;
  final String? errorMessage;

  ReceiptScanState copyWith({
    String? title,
    String? imagePath,
    bool clearImagePath = false,
    String? rawText,
    List<ReceiptItem>? items,
    int? taxAmount,
    int? serviceAmount,
    int? discountAmount,
    bool? isProcessing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReceiptScanState(
      title: title ?? this.title,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      rawText: rawText ?? this.rawText,
      items: items ?? this.items,
      taxAmount: taxAmount ?? this.taxAmount,
      serviceAmount: serviceAmount ?? this.serviceAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      isProcessing: isProcessing ?? this.isProcessing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
