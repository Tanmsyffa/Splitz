import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/core/services/pdf_service.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, required this.entry});

  final BillHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final personalDetails = entry.details;
    final participantDetails = entry.allDetails.isNotEmpty
        ? entry.allDetails
        : entry.details;
    final personalItems = entry.items;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.bgSoftGray,
        appBar: AppBar(
          title: const Text('Detail Riwayat'),
          backgroundColor: AppColors.bgSoftGray,
          foregroundColor: AppColors.textDark,
        ),
        body: Column(
          children: [
            _HeaderCard(
              entry: entry,
              personalMenuCount: personalItems.length,
              participantCount: participantDetails.length,
            ),
            const _DetailTabBar(),
            const SizedBox(height: 10),
            Expanded(
              child: TabBarView(
                children: [
                  _PersonalBreakdownTab(details: personalDetails),
                  _MyItemsTab(items: personalItems, details: personalDetails),
                  _ParticipantsTab(
                    participants: participantDetails,
                    personalDetails: personalDetails,
                  ),
                ],
              ),
            ),
            if (personalDetails.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryNavy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () async {
                      final pdfData = await PdfService.generateSplitBillPdf(
                        personalDetails,
                        entry.title,
                      );
                      await Printing.layoutPdf(
                        name: 'splitz_${entry.title.replaceAll(' ', '_')}.pdf',
                        onLayout: (_) async => pdfData,
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: const Text(
                      'Simpan PDF',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.entry,
    required this.personalMenuCount,
    required this.participantCount,
  });

  final BillHistoryEntry entry;
  final int personalMenuCount;
  final int participantCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryBlue,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondaryBlue.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Porsi Saya',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            rupiahFormatter.format(entry.totalAmount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _InfoPill(
                icon: Icons.calendar_today_rounded,
                label: entry.createdAtLabel,
              ),
              const SizedBox(width: 8),
              _InfoPill(
                icon: Icons.restaurant_menu_rounded,
                label: '$personalMenuCount menu',
              ),
              const SizedBox(width: 8),
              _InfoPill(
                icon: Icons.group_rounded,
                label: '$participantCount orang',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTabBar extends StatelessWidget {
  const _DetailTabBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
      ),
      child: TabBar(
        labelColor: AppColors.primaryNavy,
        unselectedLabelColor: AppColors.textMuted,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        indicator: BoxDecoration(
          color: AppColors.actionBgLight,
          borderRadius: BorderRadius.circular(14),
        ),
        tabs: const [
          Tab(text: 'Rincian Saya'),
          Tab(text: 'Menu Saya'),
          Tab(text: 'Peserta'),
        ],
      ),
    );
  }
}

class _PersonalBreakdownTab extends StatelessWidget {
  const _PersonalBreakdownTab({required this.details});

  final List<SplitResultLine> details;

  @override
  Widget build(BuildContext context) {
    if (details.isEmpty) {
      return const _EmptyDetail(
        icon: Icons.info_outline_rounded,
        title: 'Porsi pribadi tidak tersedia',
        message: 'Riwayat lama belum menyimpan partisipan akun ini.',
      );
    }

    final line = details.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      children: [
        _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _AvatarLabel(name: line.participantName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.participantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: AppColors.primaryNavy,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        Text(
                          'Rincian pengeluaran akun ini',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    rupiahFormatter.format(line.grandTotal),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryNavy,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _DetailRow(label: 'Subtotal Item', value: line.itemSubtotal),
              if (line.taxShare > 0)
                _DetailRow(label: 'Pajak', value: line.taxShare),
              if (line.serviceShare > 0)
                _DetailRow(label: 'Service', value: line.serviceShare),
              if (line.discountShare > 0)
                _DetailRow(
                  label: 'Diskon',
                  value: line.discountShare,
                  isDiscount: true,
                ),
              const Divider(height: 24),
              _DetailRow(
                label: 'Total Saya',
                value: line.grandTotal,
                isStrong: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MyItemsTab extends StatelessWidget {
  const _MyItemsTab({required this.items, required this.details});

  final List<BillItem> items;
  final List<SplitResultLine> details;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty || details.isEmpty) {
      return const _EmptyDetail(
        icon: Icons.restaurant_menu_rounded,
        title: 'Belum ada menu saya',
        message: 'Item yang masuk ke porsi akun ini akan tampil di sini.',
      );
    }

    final participantId = details.first.participantId;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final shareCount = item.assignedParticipantIds.length;
        final baseShare = shareCount == 0
            ? item.price
            : item.price ~/ shareCount;
        final remainder = shareCount == 0 ? 0 : item.price % shareCount;
        final isFirstAssignee =
            item.assignedParticipantIds.isNotEmpty &&
            item.assignedParticipantIds.first == participantId;
        final myShare = baseShare + (isFirstAssignee ? remainder : 0);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _SurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.actionBgLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.fastfood_rounded,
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
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shareCount > 1 ? 'Porsi 1/$shareCount' : 'Porsi penuh',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  rupiahFormatter.format(myShare),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ParticipantsTab extends StatelessWidget {
  const _ParticipantsTab({
    required this.participants,
    required this.personalDetails,
  });

  final List<SplitResultLine> participants;
  final List<SplitResultLine> personalDetails;

  @override
  Widget build(BuildContext context) {
    if (participants.isEmpty) {
      return const _EmptyDetail(
        icon: Icons.group_outlined,
        title: 'Peserta tidak tersedia',
        message: 'Daftar peserta split bill belum tersimpan.',
      );
    }

    final personalId = personalDetails.isEmpty
        ? null
        : personalDetails.first.participantId;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      itemCount: participants.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final participant = participants[index];
        final isMe = participant.participantId == personalId;

        return _SurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _AvatarLabel(name: participant.participantName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            participant.participantName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.actionBgLight,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: const Text(
                              'Saya',
                              style: TextStyle(
                                color: AppColors.secondaryBlue,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Porsi peserta',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.04),
                  ),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AvatarLabel extends StatelessWidget {
  const _AvatarLabel({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'S' : name.trim()[0].toUpperCase();

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.actionBgLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.secondaryBlue,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isDiscount = false,
    this.isStrong = false,
  });

  final String label;
  final int value;
  final bool isDiscount;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isStrong ? AppColors.textDark : AppColors.textMuted,
              fontWeight: isStrong ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            isDiscount
                ? '-${rupiahFormatter.format(value)}'
                : rupiahFormatter.format(value),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isDiscount ? Colors.redAccent : AppColors.textDark,
              fontWeight: isStrong ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: AppColors.actionBgLight,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.secondaryBlue, size: 46),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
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
