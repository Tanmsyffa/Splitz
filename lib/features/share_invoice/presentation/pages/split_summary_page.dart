import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';

import 'package:splitz/core/services/pdf_service.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_controller.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';
import 'package:splitz/features/split_bill/presentation/controllers/split_bill_controller.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SplitSummaryPage extends ConsumerStatefulWidget {
  const SplitSummaryPage({super.key});

  @override
  ConsumerState<SplitSummaryPage> createState() => _SplitSummaryPageState();
}

class _SplitSummaryPageState extends ConsumerState<SplitSummaryPage> {
  bool _saved = false;
  bool _isSavingHistory = false;
  String? _historyErrorMessage;

  Future<void> _saveToHistory() async {
    if (_saved || _isSavingHistory) return;
    final results = ref.read(splitBillControllerProvider.notifier).calculate();
    if (results.isEmpty) return;
    setState(() {
      _isSavingHistory = true;
      _historyErrorMessage = null;
    });

    final grandTotal = results.fold<int>(
      0,
      (sum, line) => sum + line.grandTotal,
    );
    final receiptState = ref.read(receiptScanControllerProvider);
    final title = receiptState.title;
    final splitState = ref.read(splitBillControllerProvider);

    final entry = BillHistoryEntry(
      id: 'h_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      totalAmount: grandTotal,
      participantCount: results.length,
      date: DateTime.now(),
      details: results,
      allDetails: results,
      items: splitState.items,
    );

    try {
      await ref
          .read(dashboardControllerProvider.notifier)
          .addHistoryEntry(entry);
      if (!mounted) return;
      setState(() {
        _saved = true;
        _isSavingHistory = false;
      });
    } catch (e, stackTrace) {
      developer.log(
        'Error saving split summary to history',
        name: 'Splitz.SplitSummaryPage',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _isSavingHistory = false;
        _historyErrorMessage =
            'Riwayat belum tersimpan. Coba kembali beberapa saat lagi.';
      });
    }
  }

  Future<void> _savePdf(List<SplitResultLine> results) async {
    final title = ref.read(receiptScanControllerProvider).title;
    final pdfData = await PdfService.generateSplitBillPdf(results, title);
    await Printing.layoutPdf(
      name: 'splitz_${title.replaceAll(' ', '_')}.pdf',
      onLayout: (_) async => pdfData,
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_saveToHistory);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(splitBillControllerProvider);
    final results = ref.watch(splitBillControllerProvider.notifier).calculate();

    return Scaffold(
      backgroundColor: AppColors.bgSoftGray,
      appBar: AppBar(
        title: const Text('Ringkasan Split Bill'),
        backgroundColor: AppColors.bgSoftGray,
        foregroundColor: AppColors.textDark,
      ),
      body: results.isEmpty
          ? const Center(child: Text('Belum ada hasil perhitungan split bill.'))
          : Column(
              children: <Widget>[
                const SizedBox(height: 14),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.04),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.035),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.check_circle, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _historyErrorMessage ??
                              (_isSavingHistory
                                  ? 'Perhitungan berhasil. Menyimpan riwayat...'
                                  : (_saved
                                        ? 'Perhitungan berhasil. Riwayat tersimpan.'
                                        : 'Perhitungan berhasil. Menyiapkan riwayat...')),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (BuildContext context, int index) {
                      final line = results[index];
                      return Container(
                            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.05),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.025),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.secondaryBlue
                                      .withValues(alpha: 0.15),
                                  child: Text(
                                    line.participantName.isNotEmpty
                                        ? line.participantName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.secondaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        line.participantName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Sub ${rupiahFormatter.format(line.itemSubtotal)}'
                                        '${line.taxShare > 0 ? " + Pajak ${rupiahFormatter.format(line.taxShare)}" : ""}'
                                        '${line.serviceShare > 0 ? " + Svc ${rupiahFormatter.format(line.serviceShare)}" : ""}'
                                        '${line.discountShare > 0 ? " - Disc ${rupiahFormatter.format(line.discountShare)}" : ""}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: AppColors.textMuted,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryNavy.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    rupiahFormatter.format(line.grandTotal),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.primaryNavy,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .animate()
                          .fadeIn(delay: (50 * index).ms, duration: 400.ms)
                          .slideX(
                            begin: 0.1,
                            end: 0,
                            curve: Curves.easeOutCubic,
                          );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: () => _savePdf(results),
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text(
                            'Simpan PDF',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryNavy,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.primaryNavy),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          RouteNames.dashboard,
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Kembali ke Dashboard'),
                    ),
                  ),
                ),
              ],
            ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
  }
}
