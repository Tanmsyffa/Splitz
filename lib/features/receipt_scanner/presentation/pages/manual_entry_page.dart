import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/features/receipt_scanner/domain/entities/receipt_item.dart';
import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_controller.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ManualEntryPage extends ConsumerStatefulWidget {
  const ManualEntryPage({super.key});

  @override
  ConsumerState<ManualEntryPage> createState() => _ManualEntryPageState();
}

class _ManualEntryPageState extends ConsumerState<ManualEntryPage> {
  final List<ReceiptItem> _items = [];
  final _titleCtrl = TextEditingController(text: 'Split Bill Manual');
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  final _taxCtrl = TextEditingController(text: '0');
  final _serviceCtrl = TextEditingController(text: '0');
  final _discountCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _titleCtrl.dispose();
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _taxCtrl.dispose();
    _serviceCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  void _addItem() {
    final name = _nameCtrl.text.trim();
    final price = parseIntFromText(_priceCtrl.text);
    final qty = parseIntFromText(_qtyCtrl.text);

    if (name.isEmpty || price <= 0 || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama, harga, dan jumlah harus diisi dengan benar'),
        ),
      );
      return;
    }

    setState(() {
      _items.add(
        ReceiptItem(
          id: 'itm_${DateTime.now().microsecondsSinceEpoch}',
          name: qty > 1 ? '$name (x$qty)' : name,
          price: price * qty,
        ),
      );
    });
    _nameCtrl.clear();
    _priceCtrl.clear();
    _qtyCtrl.text = '1';
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
  }

  void _proceed() {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tambahkan minimal 1 item')));
      return;
    }

    final notifier = ref.read(receiptScanControllerProvider.notifier);
    notifier.setTitle(
      _titleCtrl.text.trim().isEmpty
          ? 'Split Bill Manual'
          : _titleCtrl.text.trim(),
    );
    notifier.setManualItems(
      items: _items,
      tax: parseIntFromText(_taxCtrl.text),
      service: parseIntFromText(_serviceCtrl.text),
      discount: parseIntFromText(_discountCtrl.text),
    );

    Navigator.pushNamed(context, RouteNames.splitAssign);
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = _items.fold<int>(0, (sum, item) => sum + item.price);

    return Scaffold(
      backgroundColor: AppColors.bgSoftGray,
      appBar: AppBar(
        title: const Text('Input Manual'),
        backgroundColor: AppColors.bgSoftGray,
        foregroundColor: AppColors.textDark,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                children: [
                  _ManualSurface(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: _LabeledTextField(
                      controller: _titleCtrl,
                      label: 'Judul Split Bill',
                      hintText: 'Split Bill Manual',
                      icon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ManualSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tambah Item',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.primaryNavy,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 14),
                        _LabeledTextField(
                          controller: _nameCtrl,
                          label: 'Nama Item',
                          hintText: 'Contoh: Nasi goreng',
                          icon: Icons.fastfood_rounded,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _CompactTextField(
                                controller: _qtyCtrl,
                                label: 'Qty',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 7,
                              child: _CompactTextField(
                                controller: _priceCtrl,
                                label: 'Harga satuan',
                                prefixText: 'Rp ',
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 52,
                              height: 52,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.secondaryBlue,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: _addItem,
                                child: const Icon(Icons.add_rounded, size: 28),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 86),
                      child: _ManualEmptyState(),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return _ManualItemTile(
                              item: item,
                              onRemove: () => _removeItem(index),
                            )
                            .animate()
                            .fadeIn(delay: (40 * index).ms, duration: 280.ms)
                            .slideX(
                              begin: 0.06,
                              end: 0,
                              curve: Curves.easeOutCubic,
                            );
                      },
                    ),
                ],
              ),
            ),
          ),
          _ManualBottomSummary(
            subtotal: subtotal,
            taxCtrl: _taxCtrl,
            serviceCtrl: _serviceCtrl,
            discountCtrl: _discountCtrl,
            onProceed: _proceed,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 360.ms);
  }
}

class _ManualSurface extends StatelessWidget {
  const _ManualSurface({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon, color: AppColors.secondaryBlue),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
      ),
    );
  }
}

class _CompactTextField extends StatelessWidget {
  const _CompactTextField({
    required this.controller,
    required this.label,
    this.prefixText,
    this.textAlign = TextAlign.start,
  });

  final TextEditingController controller;
  final String label;
  final String? prefixText;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textAlign: textAlign,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
      ),
    );
  }
}

class _ManualEmptyState extends StatelessWidget {
  const _ManualEmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Belum ada item',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Tambahkan item dari form di atas.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _ManualItemTile extends StatelessWidget {
  const _ManualItemTile({required this.item, required this.onRemove});

  final ReceiptItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return _ManualSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.actionBgLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: AppColors.secondaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  rupiahFormatter.format(item.price),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Hapus item',
            onPressed: onRemove,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualBottomSummary extends StatelessWidget {
  const _ManualBottomSummary({
    required this.subtotal,
    required this.taxCtrl,
    required this.serviceCtrl,
    required this.discountCtrl,
    required this.onProceed,
  });

  final int subtotal;
  final TextEditingController taxCtrl;
  final TextEditingController serviceCtrl;
  final TextEditingController discountCtrl;
  final VoidCallback onProceed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _SmallField(label: 'Pajak', controller: taxCtrl),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SmallField(label: 'Service', controller: serviceCtrl),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SmallField(label: 'Diskon', controller: discountCtrl),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Subtotal',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  rupiahFormatter.format(subtotal),
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: onProceed,
                child: const Text(
                  'Lanjut Split Bill',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallField extends StatelessWidget {
  const _SmallField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}
