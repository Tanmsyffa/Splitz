import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';

import 'package:splitz/features/receipt_scanner/presentation/controllers/receipt_scan_controller.dart';
import 'package:splitz/features/auth/presentation/controllers/auth_controller.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';
import 'package:splitz/features/split_bill/presentation/controllers/split_bill_controller.dart';
import 'package:splitz/core/services/friends_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SplitAssignmentPage extends ConsumerStatefulWidget {
  const SplitAssignmentPage({super.key});

  @override
  ConsumerState<SplitAssignmentPage> createState() =>
      _SplitAssignmentPageState();
}

class _SplitAssignmentPageState extends ConsumerState<SplitAssignmentPage> {
  final TextEditingController _participantCtrl = TextEditingController();
  final List<Participant> _participants = <Participant>[];
  final Map<String, Map<String, int>> _assignments =
      <String, Map<String, int>>{};

  @override
  void initState() {
    super.initState();
    _addCurrentUserParticipant();
  }

  @override
  void dispose() {
    _participantCtrl.dispose();
    super.dispose();
  }

  void _addCurrentUserParticipant() {
    final authState = ref.read(authControllerProvider);
    final userId = authState.userId;
    if (userId == null || _participants.any((p) => p.id == userId)) return;

    final emailName = authState.email?.split('@').first;
    final displayName = authState.username?.isNotEmpty == true
        ? authState.username!
        : (emailName?.isNotEmpty == true ? emailName! : 'Saya');

    _participants.add(
      Participant(id: userId, name: displayName, username: authState.username),
    );
  }

  void _addParticipant() {
    final name = _participantCtrl.text.trim();
    if (name.isEmpty) return;
    final id = 'p_${DateTime.now().microsecondsSinceEpoch}';
    setState(() => _participants.add(Participant(id: id, name: name)));
    _participantCtrl.clear();
  }

  void _showAddParticipantDialog() {
    final searchCtrl = TextEditingController();
    final friendsService = FriendsService();
    final friendsFuture = friendsService.loadFriends();
    List<Participant> searchResults = [];
    bool isSearching = false;
    String? searchError;

    void addParticipantFromSheet(BuildContext sheetContext, Participant user) {
      if (!_participants.any((p) => p.id == user.id)) {
        setState(() => _participants.add(user));
      }
      Navigator.pop(sheetContext);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          final media = MediaQuery.of(modalContext);
          final availableHeight =
              media.size.height - media.viewInsets.bottom - media.padding.top;
          final sheetHeight = (availableHeight - 12)
              .clamp(300.0, 540.0)
              .toDouble();
          final query = searchCtrl.text.trim();

          Widget content;
          if (isSearching) {
            content = const Center(
              key: ValueKey('participant-search-loading'),
              child: CircularProgressIndicator(strokeWidth: 2.4),
            );
          } else if (searchError != null) {
            content = _ParticipantSearchState(
              key: const ValueKey('participant-search-error'),
              icon: Icons.wifi_off_rounded,
              title: 'Pencarian gagal',
              message: searchError!,
            );
          } else if (query.isNotEmpty) {
            content = searchResults.isEmpty
                ? const _ParticipantSearchState(
                    key: ValueKey('participant-search-empty'),
                    icon: Icons.person_search_rounded,
                    title: 'Pengguna tidak ditemukan',
                    message: 'Periksa username atau Splitz ID yang diketik.',
                  )
                : ListView.separated(
                    key: ValueKey(
                      'participant-search-results-${searchResults.length}',
                    ),
                    padding: EdgeInsets.zero,
                    itemCount: searchResults.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (itemContext, idx) {
                      final user = searchResults[idx];
                      final isAlreadyAdded = _participants.any(
                        (p) => p.id == user.id,
                      );
                      return _ParticipantPickerTile(
                        user: user,
                        isAlreadyAdded: isAlreadyAdded,
                        onAdd: () => addParticipantFromSheet(itemContext, user),
                      );
                    },
                  );
          } else {
            content = FutureBuilder<List<Participant>>(
              key: const ValueKey('participant-friends'),
              future: friendsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  );
                }
                if (snapshot.hasError) {
                  return const _ParticipantSearchState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Daftar teman gagal dimuat',
                    message: 'Coba buka kembali pencarian peserta.',
                  );
                }
                final friends = snapshot.data ?? const <Participant>[];
                if (friends.isEmpty) {
                  return const _ParticipantSearchState(
                    icon: Icons.group_add_rounded,
                    title: 'Belum ada teman',
                    message:
                        'Cari username atau Splitz ID untuk menambahkan peserta.',
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Daftar Teman',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: friends.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (itemContext, idx) {
                          final user = friends[idx];
                          final isAlreadyAdded = _participants.any(
                            (p) => p.id == user.id,
                          );
                          return _ParticipantPickerTile(
                            user: user,
                            isAlreadyAdded: isAlreadyAdded,
                            onAdd: () =>
                                addParticipantFromSheet(itemContext, user),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          }

          return AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: sheetHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Tambah Peserta',
                        style: Theme.of(modalContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchCtrl,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Cari username atau Splitz ID...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: AppColors.bgSoftGray,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        onChanged: (value) async {
                          final normalizedQuery = value.trim();
                          if (normalizedQuery.isEmpty) {
                            setModalState(() {
                              searchResults = [];
                              searchError = null;
                              isSearching = false;
                            });
                            return;
                          }

                          setModalState(() {
                            searchResults = [];
                            searchError = null;
                            isSearching = true;
                          });

                          try {
                            final results = await friendsService.searchUser(
                              normalizedQuery,
                            );
                            if (!mounted ||
                                !modalContext.mounted ||
                                searchCtrl.text.trim() != normalizedQuery) {
                              return;
                            }
                            setModalState(() {
                              searchResults = results;
                              searchError = null;
                              isSearching = false;
                            });
                          } catch (error) {
                            debugPrint('Error searching participant: $error');
                            if (!mounted ||
                                !modalContext.mounted ||
                                searchCtrl.text.trim() != normalizedQuery) {
                              return;
                            }
                            setModalState(() {
                              searchResults = [];
                              searchError =
                                  'Tidak bisa mencari pengguna saat ini.';
                              isSearching = false;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: content,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(searchCtrl.dispose);
  }

  void _toggleItemAssignment(
    String itemId,
    String participantId,
    int maxQuantity,
  ) {
    final current = Map<String, int>.from(
      _assignments[itemId] ?? const <String, int>{},
    );
    if ((current[participantId] ?? 0) > 0) {
      current.remove(participantId);
    } else {
      final assignedQty = current.values.fold<int>(0, (sum, qty) => sum + qty);
      if (assignedQty >= maxQuantity) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jumlah porsi item sudah penuh.')),
        );
        return;
      }
      current[participantId] = 1;
    }
    setState(() => _assignments[itemId] = current);
  }

  void _changeItemQuantity({
    required String itemId,
    required String participantId,
    required int delta,
    required int maxQuantity,
  }) {
    final current = Map<String, int>.from(
      _assignments[itemId] ?? const <String, int>{},
    );
    final currentQty = current[participantId] ?? 0;
    final assignedQty = current.values.fold<int>(0, (sum, qty) => sum + qty);

    if (delta > 0 && assignedQty >= maxQuantity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah porsi item sudah penuh.')),
      );
      return;
    }

    final nextQty = currentQty + delta;
    if (nextQty <= 0) {
      current.remove(participantId);
    } else {
      current[participantId] = nextQty;
    }

    setState(() => _assignments[itemId] = current);
  }

  void _assignEvenly(String itemId, int maxQuantity) {
    if (_participants.isEmpty) return;

    final next = <String, int>{};
    for (var index = 0; index < maxQuantity; index += 1) {
      final participant = _participants[index % _participants.length];
      next[participant.id] = (next[participant.id] ?? 0) + 1;
    }
    setState(() => _assignments[itemId] = next);
  }

  int _itemQuantity(String name) {
    final match = RegExp(r'\(x(\d+)\)\s*$').firstMatch(name);
    if (match == null) return 1;
    return int.tryParse(match.group(1) ?? '1')?.clamp(1, 999).toInt() ?? 1;
  }

  List<String> _assignedParticipantIds(String itemId) {
    final assignment = _assignments[itemId] ?? const <String, int>{};
    return assignment.entries
        .expand((entry) => List<String>.filled(entry.value, entry.key))
        .toList();
  }

  void _calculate() {
    final receipt = ref.read(receiptScanControllerProvider);
    if (_participants.isEmpty || receipt.items.isEmpty) return;

    for (final item in receipt.items) {
      final assignedCount = _assignedParticipantIds(item.id).length;
      final expectedCount = _itemQuantity(item.name);
      if (assignedCount < expectedCount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${item.name} belum dialokasikan penuh ($assignedCount/$expectedCount porsi).',
            ),
          ),
        );
        return;
      }
    }

    final items = receipt.items
        .map(
          (item) => BillItem(
            id: item.id,
            name: item.name,
            price: item.price,
            assignedParticipantIds: _assignedParticipantIds(item.id),
          ),
        )
        .toList();

    final subtotal = items.fold<int>(0, (sum, item) => sum + item.price);
    final taxPercent = subtotal == 0
        ? 0.0
        : (receipt.taxAmount / subtotal) * 100;
    final servicePercent = subtotal == 0
        ? 0.0
        : (receipt.serviceAmount / subtotal) * 100;

    final notifier = ref.read(splitBillControllerProvider.notifier);
    notifier.setParticipants(_participants);
    notifier.setItems(items);
    notifier.setTaxPercent(taxPercent);
    notifier.setServicePercent(servicePercent);
    notifier.setDiscountAmount(receipt.discountAmount);

    Navigator.pushNamed(context, RouteNames.splitSummary);
  }

  @override
  Widget build(BuildContext context) {
    final receipt = ref.watch(receiptScanControllerProvider);
    return Scaffold(
          backgroundColor: AppColors.bgSoftGray,
          appBar: AppBar(
            title: const Text('Penugasan Split Bill'),
            backgroundColor: AppColors.bgSoftGray,
            foregroundColor: AppColors.textDark,
          ),
          body: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _participantCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Partisipan',
                          hintText: 'Contoh: Andi',
                        ),
                        onSubmitted: (_) => _addParticipant(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.actionBgLight,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _showAddParticipantDialog,
                      icon: const Icon(
                        Icons.person_search,
                        color: AppColors.secondaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.secondaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _addParticipant,
                      child: const Text('Tambah'),
                    ),
                  ],
                ),
              ),
              if (_participants.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Tambahkan minimal 1 partisipan untuk membagi pengeluaran.',
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  itemCount: receipt.items.length,
                  itemBuilder: (BuildContext context, int index) {
                    final item = receipt.items[index];
                    final assignment =
                        _assignments[item.id] ?? const <String, int>{};
                    final itemQuantity = _itemQuantity(item.name);
                    final assignedQuantity = assignment.values.fold<int>(
                      0,
                      (sum, qty) => sum + qty,
                    );
                    return Container(
                          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          decoration: BoxDecoration(
                            color: AppColors.cardWhite,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(rupiahFormatter.format(item.price)),
                                const SizedBox(height: 4),
                                Text(
                                  '$assignedQuantity/$itemQuantity porsi dialokasikan',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: AppColors.textMuted),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _participants
                                      .map(
                                        (p) => _ParticipantQuantityControl(
                                          name: p.name,
                                          quantity: assignment[p.id] ?? 0,
                                          onToggle: () => _toggleItemAssignment(
                                            item.id,
                                            p.id,
                                            itemQuantity,
                                          ),
                                          onDecrease: () => _changeItemQuantity(
                                            itemId: item.id,
                                            participantId: p.id,
                                            delta: -1,
                                            maxQuantity: itemQuantity,
                                          ),
                                          onIncrease: () => _changeItemQuantity(
                                            itemId: item.id,
                                            participantId: p.id,
                                            delta: 1,
                                            maxQuantity: itemQuantity,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: _participants.isEmpty
                                      ? null
                                      : () => _assignEvenly(
                                          item.id,
                                          itemQuantity,
                                        ),
                                  child: const Text('Bagi Rata Item Ini'),
                                ),
                              ],
                            ),
                          ),
                        )
                        .animate()
                        .fadeIn(delay: (50 * index).ms, duration: 400.ms)
                        .slideX(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryNavy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _calculate,
                    child: const Text('Hitung Split Bill'),
                  ),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
  }
}

class _ParticipantPickerTile extends StatelessWidget {
  const _ParticipantPickerTile({
    required this.user,
    required this.isAlreadyAdded,
    required this.onAdd,
  });

  final Participant user;
  final bool isAlreadyAdded;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final initial = user.name.trim().isEmpty
        ? 'S'
        : user.name.trim()[0].toUpperCase();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: AppColors.actionBgLight,
          child: Text(
            initial,
            style: const TextStyle(
              color: AppColors.secondaryBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          user.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '@${user.username ?? user.id}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: isAlreadyAdded
            ? const Icon(Icons.check_circle, color: AppColors.success)
            : IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.actionBgLight,
                  foregroundColor: AppColors.secondaryBlue,
                ),
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: onAdd,
              ),
      ),
    );
  }
}

class _ParticipantQuantityControl extends StatelessWidget {
  const _ParticipantQuantityControl({
    required this.name,
    required this.quantity,
    required this.onToggle,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String name;
  final int quantity;
  final VoidCallback onToggle;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final isSelected = quantity > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.actionBgLight : AppColors.bgSoftGray,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.secondaryBlue : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected
                        ? Icons.check_rounded
                        : Icons.add_circle_outline_rounded,
                    size: 16,
                    color: AppColors.secondaryBlue,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    name,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isSelected) ...[
            const SizedBox(width: 6),
            _QuantityButton(icon: Icons.remove_rounded, onTap: onDecrease),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '$quantity',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primaryNavy,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            _QuantityButton(icon: Icons.add_rounded, onTap: onIncrease),
          ],
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppColors.secondaryBlue),
      ),
    );
  }
}

class _ParticipantSearchState extends StatelessWidget {
  const _ParticipantSearchState({
    super.key,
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
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: AppColors.actionBgLight,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.secondaryBlue, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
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
