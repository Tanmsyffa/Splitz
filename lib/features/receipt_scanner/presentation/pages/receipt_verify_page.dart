import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/app/widgets/animated_widgets.dart';
import 'package:splitz/features/receipt_scanner/domain/entities/receipt_item.dart';
import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_controller.dart';

class ReceiptVerifyPage extends ConsumerWidget {
  const ReceiptVerifyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(receiptScanControllerProvider);
    final notifier = ref.read(receiptScanControllerProvider.notifier);
    return AnimatedPageWrapper(
      child: Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Hasil Scan')),
      body: state.items.isEmpty
          ? const Center(child: Text('Belum ada item terdeteksi. Silakan scan struk.'))
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: _TitleField(
                    initialValue: state.title,
                    onChanged: notifier.setTitle,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: state.items.length,
                    itemBuilder: (BuildContext context, int index) {
                      final item = state.items[index];
                      return AnimatedListItem(
                        index: index,
                        child: _EditableItemCard(
                        item: item,
                        onChanged: (name, price) {
                          notifier.updateItem(itemId: item.id, name: name, price: price);
                        },
                      ),
                    );
                  },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: <Widget>[
                      _AmountField(
                        label: 'Pajak (Rp)',
                        initialValue: state.taxAmount.toString(),
                        onChanged: (val) => notifier.setTaxAmount(parseIntFromText(val)),
                      ),
                      const SizedBox(height: 8),
                      _AmountField(
                        label: 'Service Charge (Rp)',
                        initialValue: state.serviceAmount.toString(),
                        onChanged: (val) => notifier.setServiceAmount(parseIntFromText(val)),
                      ),
                      const SizedBox(height: 8),
                      _AmountField(
                        label: 'Diskon (Rp)',
                        initialValue: state.discountAmount.toString(),
                        onChanged: (val) => notifier.setDiscountAmount(parseIntFromText(val)),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () => Navigator.pushNamed(context, RouteNames.splitAssign),
                          child: const Text('Lanjut Penugasan Split Bill'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    ));
  }
}

class _TitleField extends StatefulWidget {
  const _TitleField({
    required this.initialValue,
    required this.onChanged,
  });

  final String initialValue;
  final void Function(String) onChanged;

  @override
  State<_TitleField> createState() => _TitleFieldState();
}

class _TitleFieldState extends State<_TitleField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.2)),
      ),
      child: TextField(
        controller: _ctrl,
        onChanged: widget.onChanged,
        decoration: const InputDecoration(
          labelText: 'Judul Split Bill',
          border: InputBorder.none,
          icon: Icon(Icons.title, color: AppColors.secondaryBlue),
        ),
      ),
    );
  }
}

class _EditableItemCard extends StatefulWidget {
  const _EditableItemCard({
    required this.item,
    required this.onChanged,
  });

  final ReceiptItem item;
  final void Function(String name, int price) onChanged;

  @override
  State<_EditableItemCard> createState() => _EditableItemCardState();
}

class _EditableItemCardState extends State<_EditableItemCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.name);
    _priceCtrl = TextEditingController(text: widget.item.price.toString());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Item'),
              onChanged: (_) => widget.onChanged(_nameCtrl.text, parseIntFromText(_priceCtrl.text)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Nominal',
                helperText: rupiahFormatter.format(parseIntFromText(_priceCtrl.text)),
              ),
              onChanged: (_) => widget.onChanged(_nameCtrl.text, parseIntFromText(_priceCtrl.text)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: initialValue,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      onChanged: onChanged,
    );
  }
}
