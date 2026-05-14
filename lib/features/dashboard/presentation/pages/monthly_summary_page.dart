import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/dashboard/presentation/controllers/dashboard_controller.dart';

class MonthlySummaryPage extends ConsumerWidget {
  const MonthlySummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardControllerProvider);
    final entries = state.historyEntries.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final reversedEntries = entries.reversed.toList();
    final total = entries.fold<int>(0, (sum, entry) => sum + entry.totalAmount);
    final now = DateTime.now();
    final monthTotal = entries
        .where(
          (entry) =>
              entry.date.month == now.month && entry.date.year == now.year,
        )
        .fold<int>(0, (sum, entry) => sum + entry.totalAmount);
    final average = entries.isEmpty ? 0 : total ~/ entries.length;

    return Scaffold(
      backgroundColor: AppColors.bgSoftGray,
      appBar: AppBar(
        title: const Text('Ringkasan Pengeluaran'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
      ),
      body: entries.isEmpty
          ? const _EmptySummary()
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SummaryHeader(
                    total: total,
                    monthTotal: monthTotal,
                    average: average,
                    transactionCount: entries.length,
                  ),
                  const SizedBox(height: 18),
                  _ExpenseChartCard(entries: entries),
                  const SizedBox(height: 18),
                  Text(
                    'Catatan Pengeluaran',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(reversedEntries.length, (index) {
                    final entry = reversedEntries[index];
                    return _ExpenseHistoryTile(entry: entry);
                  }),
                ],
              ),
            ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({
    required this.total,
    required this.monthTotal,
    required this.average,
    required this.transactionCount,
  });

  final int total;
  final int monthTotal;
  final int average;
  final int transactionCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.secondaryBlue,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Pengeluaran Saya',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            rupiahFormatter.format(total),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _StatPill(
                  label: 'Bulan ini',
                  value: rupiahFormatter.format(monthTotal),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatPill(
                  label: 'Rata-rata',
                  value: rupiahFormatter.format(average),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatPill(
                  label: 'Catatan',
                  value: transactionCount.toString(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseChartCard extends StatelessWidget {
  const _ExpenseChartCard({required this.entries});

  final List<BillHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final highest = entries.fold<int>(
      0,
      (maxValue, entry) => math.max(maxValue, entry.totalAmount),
    );
    final latest = entries.last;
    final average =
        entries.fold<int>(0, (sum, entry) => sum + entry.totalAmount) ~/
        entries.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.actionBgLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.show_chart_rounded,
                  color: AppColors.secondaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grafik Pengeluaran',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Tiap titik adalah satu split bill milik saya',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _ChartMetric(
                  label: 'Transaksi',
                  value: entries.length.toString(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ChartMetric(
                  label: 'Rata-rata',
                  value: rupiahFormatter.format(average),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            width: double.infinity,
            child: CustomPaint(painter: _ExpenseChartPainter(entries: entries)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ChartCaption(
                  label: 'Tertinggi',
                  value: rupiahFormatter.format(highest),
                ),
              ),
              Expanded(
                child: _ChartCaption(
                  label: 'Terakhir',
                  value: rupiahFormatter.format(latest.totalAmount),
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartMetric extends StatelessWidget {
  const _ChartMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseChartPainter extends CustomPainter {
  const _ExpenseChartPainter({required this.entries});

  final List<BillHistoryEntry> entries;

  @override
  void paint(Canvas canvas, Size size) {
    final chartLeft = 8.0;
    final chartRight = size.width - 8;
    final chartTop = 14.0;
    final chartBottom = size.height - 26;
    final chartHeight = chartBottom - chartTop;
    final chartWidth = chartRight - chartLeft;
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;
    final verticalGridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = AppColors.secondaryBlue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = Paint()
      ..color = AppColors.secondaryBlue.withValues(alpha: 0.12);
    final dotPaint = Paint()..color = AppColors.secondaryBlue;
    final dotBorderPaint = Paint()..color = Colors.white;

    for (var i = 0; i < 4; i++) {
      final y = chartTop + (chartHeight / 3) * i;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
    }

    if (entries.length > 1) {
      for (var i = 0; i < entries.length; i++) {
        final x = chartLeft + (chartWidth / (entries.length - 1)) * i;
        canvas.drawLine(
          Offset(x, chartTop),
          Offset(x, chartBottom),
          verticalGridPaint,
        );
      }
    }

    final maxAmount = entries.fold<int>(
      0,
      (maxValue, entry) => math.max(maxValue, entry.totalAmount),
    );
    final minAmount = entries.fold<int>(
      maxAmount,
      (minValue, entry) => math.min(minValue, entry.totalAmount),
    );
    final range = math.max(1, maxAmount - minAmount);
    final points = <Offset>[];

    for (var i = 0; i < entries.length; i++) {
      final x = entries.length == 1
          ? size.width / 2
          : chartLeft + (chartWidth / (entries.length - 1)) * i;
      final normalized = entries.length == 1
          ? 0.5
          : (entries[i].totalAmount - minAmount) / range;
      final y = chartBottom - (normalized * (chartHeight * 0.82));
      points.add(Offset(x, y));
    }

    if (points.isEmpty) return;

    if (points.length == 1) {
      final guidePaint = Paint()
        ..color = AppColors.secondaryBlue.withValues(alpha: 0.18)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(chartLeft, points.first.dy),
        Offset(chartRight, points.first.dy),
        guidePaint,
      );
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final controlX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        controlX,
        previous.dy,
        controlX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, chartBottom)
      ..lineTo(points.first.dx, chartBottom)
      ..close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    for (final point in points) {
      canvas.drawCircle(point, 6, dotBorderPaint);
      canvas.drawCircle(point, 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ExpenseChartPainter oldDelegate) {
    return oldDelegate.entries != entries;
  }
}

class _ChartCaption extends StatelessWidget {
  const _ChartCaption({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ExpenseHistoryTile extends StatelessWidget {
  const _ExpenseHistoryTile({required this.entry});

  final BillHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.actionBgLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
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
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  entry.createdAtLabel,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            rupiahFormatter.format(entry.totalAmount),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySummary extends StatelessWidget {
  const _EmptySummary();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.actionBgLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.show_chart_rounded,
                size: 56,
                color: AppColors.secondaryBlue,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Belum ada pengeluaran',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Buat split bill pertama untuk melihat grafik pengeluaran pribadi.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
