import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_colors.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/app/widgets/animated_widgets.dart';
import 'package:splitz/core/services/friends_service.dart';
import 'package:splitz/core/services/supabase_service.dart';
import 'package:splitz/features/auth/presentation/controllers/auth_controller.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:splitz/features/dashboard/presentation/controllers/dashboard_state.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';
import 'package:splitz/core/services/notification_service.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_animate/flutter_animate.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(dashboardControllerProvider.notifier).refresh();
    }
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    if (index == 0 || index == 1) {
      ref.read(dashboardControllerProvider.notifier).refresh();
    }
  }

  // Map nav index (0,1,3,4) to tab widget - index 2 is the FAB gap
  Widget _buildActiveTab(DashboardState state) {
    switch (_currentIndex) {
      case 0:
        return _DashboardHomeTab(state: state, onSwitchTab: _selectTab);
      case 1:
        return _HistoryTab(state: state, onDeleteHistory: _deleteHistoryEntry);
      case 3:
        return const _FriendsTab();
      case 4:
        final authState = ref.watch(authControllerProvider);
        return _ProfileTab(
          email: authState.email ?? '-',
          username: authState.username ?? '-',
          userId: authState.splitzId ?? authState.userId ?? '-',
          onLogout: () async {
            await ref.read(authControllerProvider.notifier).logout();
            if (!mounted) return;
            Navigator.pushNamedAndRemoveUntil(
              context,
              RouteNames.login,
              (route) => false,
            );
          },
        );
      default:
        return _DashboardHomeTab(state: state, onSwitchTab: _selectTab);
    }
  }

  Future<void> _deleteHistoryEntry(BillHistoryEntry entry) async {
    try {
      await ref
          .read(dashboardControllerProvider.notifier)
          .deleteHistoryEntry(entry);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Riwayat dihapus')));
    } catch (error) {
      debugPrint('Error deleting history entry: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus riwayat.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgSoftGray,
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 360),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey<int>(_currentIndex),
          child: _buildActiveTab(state),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _NavBarItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      isSelected: _currentIndex == 0,
                      onTap: () => _selectTab(0),
                    ),
                    _NavBarItem(
                      icon: Icons.history_rounded,
                      label: 'Riwayat',
                      isSelected: _currentIndex == 1,
                      onTap: () => _selectTab(1),
                    ),
                    // Floating Action Button Style inside the navbar
                    GestureDetector(
                      onTap: () =>
                          Navigator.pushNamed(context, RouteNames.scanner),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF2563EB,
                          ), // Using the solid blue from the image
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF2563EB,
                              ).withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.document_scanner_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ).animate().scale(
                      delay: 200.ms,
                      duration: 400.ms,
                      curve: Curves.easeOutBack,
                    ),
                    _NavBarItem(
                      icon: Icons.group_rounded,
                      label: 'Teman',
                      isSelected: _currentIndex == 3,
                      onTap: () => _selectTab(3),
                    ),
                    _NavBarItem(
                      icon: Icons.person_rounded,
                      label: 'Profil',
                      isSelected: _currentIndex == 4,
                      onTap: () => _selectTab(4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? AppColors.secondaryBlue : AppColors.textMuted,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppColors.secondaryBlue : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardHomeTab extends StatelessWidget {
  const _DashboardHomeTab({required this.state, required this.onSwitchTab});

  final DashboardState state;
  final void Function(int) onSwitchTab;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final previousMonth = now.month == 1
        ? DateTime(now.year - 1, 12)
        : DateTime(now.year, now.month - 1);
    final previousMonthTotal = state.historyEntries
        .where(
          (entry) =>
              entry.date.month == previousMonth.month &&
              entry.date.year == previousMonth.year,
        )
        .fold<int>(0, (sum, entry) => sum + entry.totalAmount);
    final trendPercent = previousMonthTotal == 0
        ? 0
        : (((state.monthlyTotal - previousMonthTotal) / previousMonthTotal) *
                  100)
              .round();
    final trendLabel =
        '${trendPercent > 0 ? '+' : ''}$trendPercent% dari bulan lalu';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: Stack(
        children: <Widget>[
          const _CurvedHeader(),
          Padding(
            padding: const EdgeInsets.only(top: 104),
            child: Column(
              children: <Widget>[
                _FloatingSummaryCard(
                      monthlyTotal: state.monthlyTotal,
                      monthlyTrendLabel: trendLabel,
                      onTapScan: () =>
                          Navigator.pushNamed(context, RouteNames.scanner),
                      onTapSplit: () =>
                          Navigator.pushNamed(context, RouteNames.manualEntry),
                      onTapHistory: () => onSwitchTab(1),
                      onTapFriends: () => onSwitchTab(3),
                    )
                    .animate()
                    .fadeIn(duration: 400.ms, curve: Curves.easeOut)
                    .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 16),
                _InsightBanner(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.monthlySummary,
                      ),
                    )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 400.ms)
                    .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 24),
                Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _HistorySection(
                        isLoading: state.isLoadingHistory,
                        entries: state.historyEntries,
                        showSeeAll: true,
                        showCreateButton: true,
                        onTapSeeAll: () => onSwitchTab(1),
                        onTapCreate: () =>
                            Navigator.pushNamed(context, RouteNames.scanner),
                      ),
                    )
                    .animate()
                    .fadeIn(delay: 400.ms, duration: 400.ms)
                    .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSheet extends StatefulWidget {
  const _NotificationSheet();

  @override
  State<_NotificationSheet> createState() => _NotificationSheetState();
}

class _NotificationSheetState extends State<_NotificationSheet> {
  final _notifService = NotificationService();
  final _friendsService = FriendsService();
  RealtimeChannel? _notificationChannel;

  List<_NotificationEntry> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifs();
    _subscribeToChanges();
  }

  @override
  void dispose() {
    final channel = _notificationChannel;
    if (channel != null) {
      SupabaseService.client.removeChannel(channel);
    }
    super.dispose();
  }

  void _subscribeToChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    _notificationChannel = SupabaseService.client
        .channel('notification-sheet-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (_) => _loadNotifs(showLoading: false),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friend_requests',
          callback: (_) => _loadNotifs(showLoading: false),
        )
        .subscribe();
  }

  Future<void> _loadNotifs({bool showLoading = true}) async {
    if (mounted && showLoading) {
      setState(() => _isLoading = true);
    }
    var hadError = false;
    var notifs = <NotificationItem>[];
    var pendingRequests = <FriendRequest>[];

    try {
      notifs = await _notifService.loadNotifications();
      try {
        await _notifService.markAllAsRead();
      } catch (error) {
        debugPrint('Error marking notifications as read: $error');
      }
    } catch (error) {
      debugPrint('Error loading notifications: $error');
      hadError = true;
    }

    try {
      pendingRequests = await _friendsService.loadPendingRequests();
    } catch (error) {
      debugPrint(
        'Error loading pending friend requests for notifications: $error',
      );
      hadError = true;
    }

    final entries = _mergeNotifications(notifs, pendingRequests);
    if (!mounted) return;
    setState(() {
      _notifications = entries;
      _isLoading = false;
    });

    if (hadError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sebagian notifikasi gagal dimuat.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  List<_NotificationEntry> _mergeNotifications(
    List<NotificationItem> notifs,
    List<FriendRequest> pendingRequests,
  ) {
    final pendingSenderIds = pendingRequests
        .map((request) => request.senderId)
        .toSet();
    final entries = <_NotificationEntry>[];
    for (final notif in notifs) {
      if (notif.type == 'friend_request') {
        final senderId = notif.data['sender_id'] as String?;
        if (senderId == null || !pendingSenderIds.contains(senderId)) {
          continue;
        }
      }
      entries.add(_NotificationEntry.fromNotification(notif));
    }
    final notifiedSenderIds = notifs
        .where((notif) => notif.type == 'friend_request')
        .map((notif) => notif.data['sender_id'])
        .whereType<String>()
        .toSet();

    for (final request in pendingRequests) {
      if (notifiedSenderIds.contains(request.senderId)) continue;
      entries.add(_NotificationEntry.fromFriendRequest(request));
    }

    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<void> _acceptFriendRequest(_NotificationEntry notif) async {
    final senderId = notif.data['sender_id'] as String?;
    if (senderId == null) return;

    try {
      await _friendsService.acceptRequestBySender(senderId);
      final notification = notif.notification;
      if (notification != null) {
        await _notifService.deleteNotification(notification.id);
      }
      if (!mounted) return;
      setState(() {
        final index = _notifications.indexWhere((item) => item.id == notif.id);
        if (index != -1) {
          _notifications[index] = notif.copyWith(
            type: 'friend_status',
            title: 'Pertemanan Ditambahkan',
            body:
                'Kamu dan ${_senderNameFromBody(notif.body)} sekarang berteman.',
            clearNotification: true,
          );
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pertemanan diterima.')));
    } catch (error) {
      debugPrint('Error accepting notification request: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menerima permintaan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _declineFriendRequest(_NotificationEntry notif) async {
    final senderId = notif.data['sender_id'] as String?;
    if (senderId == null) return;

    final previous = List<_NotificationEntry>.from(_notifications);
    setState(() {
      _notifications.removeWhere((item) => item.id == notif.id);
    });

    try {
      await _friendsService.declineRequestBySender(senderId);
      final notification = notif.notification;
      if (notification != null) {
        await _notifService.deleteNotification(notification.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Permintaan ditolak.')));
    } catch (error) {
      debugPrint('Error declining notification request: $error');
      if (!mounted) return;
      setState(() => _notifications = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menolak permintaan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  String _senderNameFromBody(String body) {
    final separatorIndex = body.indexOf(' ingin ');
    if (separatorIndex <= 0) return 'pengguna ini';
    return body.substring(0, separatorIndex);
  }

  Future<void> _deleteNotification(_NotificationEntry notif) async {
    final notification = notif.notification;
    if (notification == null) {
      setState(() {
        _notifications.removeWhere((item) => item.id == notif.id);
      });
      return;
    }

    final previous = List<_NotificationEntry>.from(_notifications);
    setState(() {
      _notifications.removeWhere((item) => item.id == notif.id);
    });

    try {
      await _notifService.deleteNotification(notification.id);
    } catch (error) {
      debugPrint('Error deleting notification: $error');
      if (!mounted) return;
      setState(() => _notifications = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus notifikasi.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifikasi',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_notifications.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgSoftGray,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    color: AppColors.secondaryBlue,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belum ada notifikasi baru saat ini.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _notifications.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final notif = _notifications[index];
                  IconData icon;
                  Color iconColor;

                  if (notif.type == 'friend_request') {
                    icon = Icons.person_add_alt_1;
                    iconColor = AppColors.secondaryBlue;
                  } else if (notif.type == 'split_invite') {
                    icon = Icons.receipt_long;
                    iconColor = AppColors.primaryNavy;
                  } else {
                    icon = Icons.notifications;
                    iconColor = Colors.orange;
                  }

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: iconColor.withValues(alpha: 0.1),
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                    title: Text(
                      notif.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(notif.body, style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(
                          timeago.format(notif.createdAt, locale: 'id'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (notif.type == 'friend_request' &&
                            notif.data.containsKey('sender_id')) ...[
                          TextButton(
                            onPressed: () => _declineFriendRequest(notif),
                            child: const Text('Tolak'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.secondaryBlue,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => _acceptFriendRequest(notif),
                            child: const Text('Terima'),
                          ),
                        ] else if (notif.notification != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Hapus notifikasi',
                            onPressed: () => _deleteNotification(notif),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationEntry {
  const _NotificationEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.createdAt,
    this.notification,
  });

  factory _NotificationEntry.fromNotification(NotificationItem item) {
    return _NotificationEntry(
      id: item.id,
      type: item.type,
      title: item.title,
      body: item.body,
      data: item.data,
      createdAt: item.createdAt,
      notification: item,
    );
  }

  factory _NotificationEntry.fromFriendRequest(FriendRequest request) {
    return _NotificationEntry(
      id: 'friend_request_${request.id}',
      type: 'friend_request',
      title: 'Permintaan Pertemanan',
      body: '${request.senderName} ingin menjadi teman kamu.',
      data: {'sender_id': request.senderId},
      createdAt: request.createdAt,
    );
  }

  _NotificationEntry copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    NotificationItem? notification,
    bool clearNotification = false,
  }) {
    return _NotificationEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      notification: clearNotification
          ? null
          : (notification ?? this.notification),
    );
  }

  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final NotificationItem? notification;
}

class _CurvedHeader extends ConsumerStatefulWidget {
  const _CurvedHeader();

  @override
  ConsumerState<_CurvedHeader> createState() => _CurvedHeaderState();
}

class _CurvedHeaderState extends ConsumerState<_CurvedHeader> {
  final _notifService = NotificationService();
  final _friendsService = FriendsService();
  RealtimeChannel? _badgeChannel;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _checkUnread();
    _subscribeToBadgeChanges();
  }

  @override
  void dispose() {
    final channel = _badgeChannel;
    if (channel != null) {
      SupabaseService.client.removeChannel(channel);
    }
    super.dispose();
  }

  void _subscribeToBadgeChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    _badgeChannel = SupabaseService.client
        .channel('notification-badge-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (_) => _checkUnread(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friend_requests',
          callback: (_) => _checkUnread(),
        )
        .subscribe();
  }

  Future<void> _checkUnread() async {
    var notifs = <NotificationItem>[];
    var pendingRequests = <FriendRequest>[];

    try {
      notifs = await _notifService.loadNotifications();
    } catch (error) {
      debugPrint('Error counting unread notifications: $error');
    }

    try {
      pendingRequests = await _friendsService.loadPendingRequests();
    } catch (error) {
      debugPrint('Error counting pending friend requests: $error');
    }

    final unreadNonFriendNotifs = notifs.where((notif) {
      if (notif.type != 'friend_request') return !notif.isRead;
      final senderId = notif.data['sender_id'] as String?;
      return !notif.isRead &&
          !pendingRequests.any((request) => request.senderId == senderId);
    }).length;
    final count = unreadNonFriendNotifs + pendingRequests.length;
    if (mounted) {
      setState(() => _unreadCount = count);
    }
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const _NotificationSheet(),
    ).then((_) {
      _checkUnread();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final username = authState.username;
    final email = authState.email ?? '';

    final nameToDisplay =
        (username != null && username.isNotEmpty && username != '-')
        ? username
        : (email.isNotEmpty ? email.split('@').first : 'Pengguna');

    final displayName =
        nameToDisplay[0].toUpperCase() + nameToDisplay.substring(1);

    return SizedBox(
      height: 290,
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.secondaryBlue,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
          ),
          // Sweeping Curves (Simulated with large overlapping circles)
          Positioned(
            top: -150,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -150,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03),
              ),
            ),
          ),
          // Content
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: const CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(0xFF1D4ED8), // solid blue
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Hello, $displayName!',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
                                ),
                          ),
                          Text(
                            'Welcome back to Splitz',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w400,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => _showNotificationSheet(context),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        if (_unreadCount > 0)
                          Positioned(
                            right: 2,
                            top: 2,
                            child:
                                Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF43F5E), // Pink dot
                                        shape: BoxShape.circle,
                                      ),
                                    )
                                    .animate(
                                      onPlay: (controller) =>
                                          controller.repeat(),
                                    )
                                    .scale(
                                      begin: const Offset(1, 1),
                                      end: const Offset(1.2, 1.2),
                                      duration: 1.seconds,
                                      curve: Curves.easeInOut,
                                    )
                                    .then()
                                    .scale(
                                      begin: const Offset(1.2, 1.2),
                                      end: const Offset(1, 1),
                                      duration: 1.seconds,
                                      curve: Curves.easeInOut,
                                    ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingSummaryCard extends StatefulWidget {
  const _FloatingSummaryCard({
    required this.monthlyTotal,
    required this.monthlyTrendLabel,
    required this.onTapScan,
    required this.onTapSplit,
    required this.onTapHistory,
    required this.onTapFriends,
  });

  final int monthlyTotal;
  final String monthlyTrendLabel;
  final VoidCallback onTapScan;
  final VoidCallback onTapSplit;
  final VoidCallback onTapHistory;
  final VoidCallback onTapFriends;

  @override
  State<_FloatingSummaryCard> createState() => _FloatingSummaryCardState();
}

class _FloatingSummaryCardState extends State<_FloatingSummaryCard> {
  bool _isBalanceVisible = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PENGELUARAN SAYA BULAN INI',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.2),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                      child: Text(
                        _isBalanceVisible
                            ? rupiahFormatter.format(widget.monthlyTotal)
                            : '******',
                        key: ValueKey<bool>(_isBalanceVisible),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.w900,
                              fontSize: 34,
                              letterSpacing: 0,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.actionBgLight.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: Color(0xFF2563EB),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.monthlyTrendLabel,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () =>
                        setState(() => _isBalanceVisible = !_isBalanceVisible),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bgSoftGray,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          _isBalanceVisible
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          key: ValueKey<bool>(_isBalanceVisible),
                          color: AppColors.primaryNavy,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _WalletIllustration(),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.01),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.document_scanner_rounded,
                    label: 'Scan',
                    onTap: widget.onTapScan,
                    delay: 0,
                  ),
                ),
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.calculate_rounded,
                    label: 'Manual',
                    onTap: widget.onTapSplit,
                    delay: 50,
                  ),
                ),
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.history_rounded,
                    label: 'Riwayat',
                    onTap: widget.onTapHistory,
                    delay: 100,
                  ),
                ),
                Expanded(
                  child: _QuickActionButton(
                    icon: Icons.group_rounded,
                    label: 'Teman',
                    onTap: widget.onTapFriends,
                    delay: 150,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletIllustration extends StatelessWidget {
  const _WalletIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 74,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 4,
            top: 8,
            child: Transform.rotate(
              angle: 0.18,
              child: Container(
                width: 54,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFC7D2FE),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.16),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 24,
            top: 24,
            child: Container(
              width: 48,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF60A5FA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          Positioned(
            right: -2,
            bottom: 4,
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFDE68A),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Text(
                'Rp',
                style: TextStyle(
                  color: Color(0xFFB45309),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Positioned(
            left: 6,
            top: 14,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFF818CF8).withValues(alpha: 0.7),
              size: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatefulWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.delay,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int delay;

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onTap();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      behavior: HitTestBehavior.opaque,
      child:
          AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) =>
                Transform.scale(scale: _scaleAnimation.value, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: const Color(0xFFEFF6FF),
                    border: Border.all(
                      color: const Color(0xFFDBEAFE),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: const Color(0xFF1D4ED8),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ).animate().scale(
            delay: widget.delay.ms,
            duration: 300.ms,
            curve: Curves.easeOutBack,
          ),
    );
  }
}

class _InsightBanner extends StatelessWidget {
  const _InsightBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.insights_rounded,
                color: Color(0xFF6366F1),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Lihat Ringkasan Bulanan",
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "Anda bulan ini!",
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({
    required this.isLoading,
    required this.entries,
    this.showSeeAll = false,
    this.showCreateButton = false,
    this.frameEmptyState = true,
    this.onTapSeeAll,
    this.onTapCreate,
    this.onDeleteEntry,
  });

  final bool isLoading;
  final List<BillHistoryEntry> entries;
  final bool showSeeAll;
  final bool showCreateButton;
  final bool frameEmptyState;
  final VoidCallback? onTapSeeAll;
  final VoidCallback? onTapCreate;
  final Future<void> Function(BillHistoryEntry)? onDeleteEntry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: [
            Expanded(
              child: Text(
                'Riwayat Split Bill',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            if (showSeeAll && onTapSeeAll != null)
              TextButton(
                onPressed: onTapSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondaryBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat semua',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Builder(
          builder: (BuildContext context) {
            if (isLoading) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (entries.isEmpty) {
              final emptyContent = Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _ReceiptEmptyIllustration(),
                    const SizedBox(height: 22),
                    Text(
                      'Belum ada riwayat split bill.',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mulai scan atau buat split bill pertama kamu!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (showCreateButton && onTapCreate != null) ...[
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          elevation: 10,
                          shadowColor: const Color(
                            0xFF2563EB,
                          ).withValues(alpha: 0.34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        onPressed: onTapCreate,
                        icon: const Icon(Icons.document_scanner_rounded),
                        label: const Text(
                          'Buat Split Bill',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
              );

              if (!frameEmptyState) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 90),
                  child: emptyContent,
                );
              }

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 34, 24, 34),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.04),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: emptyContent,
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              separatorBuilder: (_, index) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final entry = entries[index];
                return InkWell(
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          RouteNames.historyDetail,
                          arguments: entry,
                        );
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.04),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.035),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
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
                                Icons.receipt_long_rounded,
                                color: AppColors.secondaryBlue,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryNavy,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${entry.createdAtLabel} - ${entry.participantCount} peserta',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              flex: 0,
                              child: Text(
                                rupiahFormatter.format(entry.totalAmount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primaryNavy,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (onDeleteEntry != null)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 34,
                                  height: 34,
                                ),
                                tooltip: 'Hapus riwayat',
                                onPressed: () => _confirmDelete(context, entry),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 19,
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(delay: (50 * index).ms, duration: 400.ms)
                    .slideX(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
              },
            );
          },
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BillHistoryEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Riwayat'),
        content: const Text(
          'Riwayat ini akan dihapus dari akun Anda. Peserta lain tetap bisa melihat riwayat mereka.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await onDeleteEntry?.call(entry);
    }
  }
}

class _ReceiptEmptyIllustration extends StatelessWidget {
  const _ReceiptEmptyIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      height: 122,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 106,
            height: 106,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFDBEAFE), width: 1.2),
            ),
          ),
          Positioned(
            top: 6,
            right: 20,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFF93C5FD).withValues(alpha: 0.85),
              size: 18,
            ),
          ),
          Positioned(
            left: 16,
            bottom: 24,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFFBFDBFE).withValues(alpha: 0.95),
              size: 14,
            ),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Color(0xFF93C5FD),
              size: 48,
            ),
          ),
          Positioned(
            right: 22,
            bottom: 18,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: const Color(0xFF93C5FD),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.state, required this.onDeleteHistory});

  final DashboardState state;
  final Future<void> Function(BillHistoryEntry) onDeleteHistory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
            child: _HistorySection(
              isLoading: state.isLoadingHistory,
              entries: state.historyEntries,
              frameEmptyState: false,
              onDeleteEntry: onDeleteHistory,
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
  }
}

class _FriendsTab extends StatefulWidget {
  const _FriendsTab();

  @override
  State<_FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends State<_FriendsTab> {
  final _friendsService = FriendsService();
  final _searchCtrl = TextEditingController();
  final _friendSearchCtrl = TextEditingController();
  RealtimeChannel? _friendsChannel;
  List<Participant> _friends = [];
  List<FriendRequest> _pendingRequests = [];
  List<Participant> _searchResults = [];
  String _friendFilter = '';
  String? _searchError;
  bool _isLoading = true;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _subscribeToFriendChanges();
  }

  @override
  void dispose() {
    final channel = _friendsChannel;
    if (channel != null) {
      SupabaseService.client.removeChannel(channel);
    }
    _searchCtrl.dispose();
    _friendSearchCtrl.dispose();
    super.dispose();
  }

  void _subscribeToFriendChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    _friendsChannel = SupabaseService.client
        .channel('friends-tab-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friend_requests',
          callback: (_) => _loadData(showLoading: false),
        )
        .subscribe();
  }

  Future<void> _loadData({bool showLoading = true}) async {
    if (showLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final friends = await _friendsService.loadFriends();
      final requests = await _friendsService.loadPendingRequests();
      if (!mounted) return;
      setState(() {
        _friends = friends;
        _pendingRequests = requests;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Error loading friends data: $error');
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat data teman.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _sendFriendRequest(String id) async {
    try {
      await _friendsService.sendFriendRequest(id);
      _searchCtrl.clear();
      setState(() => _searchResults = []);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permintaan pertemanan terkirim')),
      );
      await _loadData();
    } catch (error) {
      debugPrint('Error sending friend request: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim permintaan pertemanan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _removeFriend(String id) async {
    try {
      await _friendsService.removeFriend(id);
      await _loadData();
    } catch (error) {
      debugPrint('Error removing friend: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus teman.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _acceptRequest(String id) async {
    try {
      await _friendsService.acceptRequest(id);
      await _loadData();
    } catch (error) {
      debugPrint('Error accepting friend request: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menerima permintaan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _declineRequest(String id) async {
    try {
      await _friendsService.declineRequest(id);
      await _loadData();
    } catch (error) {
      debugPrint('Error declining friend request: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menolak permintaan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showAddDialog() {
    _searchCtrl.clear();
    _searchResults = [];
    _searchError = null;
    _isSearching = false;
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
              .clamp(280.0, 520.0)
              .toDouble();
          final query = _searchCtrl.text.trim();

          Widget resultContent;
          if (_isSearching) {
            resultContent = const Center(
              key: ValueKey('search-loading'),
              child: CircularProgressIndicator(strokeWidth: 2.4),
            );
          } else if (_searchError != null) {
            resultContent = _FriendSearchState(
              key: const ValueKey('search-error'),
              icon: Icons.wifi_off_rounded,
              title: 'Pencarian gagal',
              message: _searchError!,
            );
          } else if (query.isEmpty) {
            resultContent = const _FriendSearchState(
              key: ValueKey('search-empty-query'),
              icon: Icons.search_rounded,
              title: 'Cari teman baru',
              message: 'Masukkan username atau Splitz ID pengguna.',
            );
          } else if (_searchResults.isEmpty) {
            resultContent = const _FriendSearchState(
              key: ValueKey('search-empty-result'),
              icon: Icons.person_search_rounded,
              title: 'Pengguna tidak ditemukan',
              message: 'Periksa kembali username atau Splitz ID.',
            );
          } else {
            resultContent = ListView.separated(
              key: ValueKey('search-results-${_searchResults.length}'),
              padding: EdgeInsets.zero,
              itemCount: _searchResults.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (itemContext, idx) {
                final user = _searchResults[idx];
                final initial = user.name.trim().isEmpty
                    ? 'S'
                    : user.name.trim()[0].toUpperCase();

                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.04),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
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
                    trailing: IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.actionBgLight,
                        foregroundColor: AppColors.secondaryBlue,
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      onPressed: () {
                        _sendFriendRequest(user.id);
                        Navigator.pop(itemContext);
                      },
                    ),
                  ),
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
                        'Cari Pengguna',
                        style: Theme.of(modalContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchCtrl,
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
                          suffixIcon: _isSearching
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
                              _searchResults = [];
                              _searchError = null;
                              _isSearching = false;
                            });
                            return;
                          }

                          setModalState(() {
                            _searchResults = [];
                            _searchError = null;
                            _isSearching = true;
                          });

                          try {
                            final results = await _friendsService.searchUser(
                              normalizedQuery,
                            );
                            if (!mounted ||
                                !modalContext.mounted ||
                                _searchCtrl.text.trim() != normalizedQuery) {
                              return;
                            }
                            setModalState(() {
                              _searchResults = results;
                              _searchError = null;
                              _isSearching = false;
                            });
                          } catch (error) {
                            debugPrint('Error searching user: $error');
                            if (!mounted ||
                                !modalContext.mounted ||
                                _searchCtrl.text.trim() != normalizedQuery) {
                              return;
                            }
                            setModalState(() {
                              _searchResults = [];
                              _searchError =
                                  'Tidak bisa mencari pengguna saat ini.';
                              _isSearching = false;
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
                          child: resultContent,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final normalizedFilter = _friendFilter.trim().toLowerCase();
    final visibleFriends = normalizedFilter.isEmpty
        ? _friends
        : _friends.where((friend) {
            final username = friend.username ?? '';
            return friend.name.toLowerCase().contains(normalizedFilter) ||
                username.toLowerCase().contains(normalizedFilter) ||
                friend.id.toLowerCase().contains(normalizedFilter);
          }).toList();

    return AnimatedPageWrapper(
      child: SafeArea(
        bottom: false,
        child: DefaultTabController(
          length: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Teman',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.actionBgLight,
                      ),
                      onPressed: _showAddDialog,
                      icon: const Icon(
                        Icons.person_add_alt_1,
                        color: AppColors.secondaryBlue,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TabBar(
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textMuted,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    color: AppColors.primaryNavy,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryNavy.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    const Tab(text: 'Daftar Teman'),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Permintaan'),
                          if (_pendingRequests.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${_pendingRequests.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // Tab 1: Daftar Teman
                    _friends.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF2563EB,
                                            ).withValues(alpha: 0.15),
                                            blurRadius: 30,
                                            spreadRadius: 10,
                                          ),
                                        ],
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEFF6FF),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.group_add_rounded,
                                          size: 56,
                                          color: Color(0xFF2563EB),
                                        ),
                                      ),
                                    )
                                    .animate(
                                      onPlay: (c) => c.repeat(reverse: true),
                                    )
                                    .scaleXY(
                                      begin: 1.0,
                                      end: 1.05,
                                      duration: 2.seconds,
                                      curve: Curves.easeInOut,
                                    ),
                                const SizedBox(height: 32),
                                Text(
                                  'Belum ada teman',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryNavy,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tambahkan teman untuk mulai\nmembagi pengeluaran bersama.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: AppColors.textMuted,
                                        height: 1.5,
                                      ),
                                ),
                                const SizedBox(height: 32),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    elevation: 8,
                                    shadowColor: const Color(
                                      0xFF2563EB,
                                    ).withValues(alpha: 0.34),
                                  ),
                                  onPressed: _showAddDialog,
                                  icon: const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 20,
                                  ),
                                  label: const Text(
                                    'Cari Teman',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(24, 22, 24, 120),
                            children: [
                              Container(
                                height: 58,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.025,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _friendSearchCtrl,
                                  onChanged: (value) =>
                                      setState(() => _friendFilter = value),
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: AppColors.primaryNavy,
                                        fontWeight: FontWeight.w600,
                                      ),
                                  decoration: InputDecoration(
                                    hintText: 'Cari teman...',
                                    hintStyle: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: AppColors.textMuted.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontWeight: FontWeight.w500,
                                        ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      color: AppColors.primaryNavy,
                                      size: 26,
                                    ),
                                    filled: true,
                                    fillColor: Colors.transparent,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 17,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Teman Anda',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: AppColors.textDark,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                  ),
                                  Text(
                                    '${visibleFriends.length} Teman',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.primaryNavy,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (visibleFriends.isEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 22,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: Colors.black.withValues(
                                        alpha: 0.04,
                                      ),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.035,
                                        ),
                                        blurRadius: 24,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          color: AppColors.actionBgLight,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.person_search_rounded,
                                          color: AppColors.secondaryBlue,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          'Teman tidak ditemukan',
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
                              else
                                ...List.generate(visibleFriends.length, (
                                  index,
                                ) {
                                  final friend = visibleFriends[index];
                                  return Padding(
                                        padding: EdgeInsets.only(
                                          bottom:
                                              index == visibleFriends.length - 1
                                              ? 0
                                              : 12,
                                        ),
                                        child: _FriendListTile(
                                          friend: friend,
                                          onRemove: () =>
                                              _removeFriend(friend.id),
                                        ),
                                      )
                                      .animate()
                                      .fadeIn(
                                        delay: (50 * index).ms,
                                        duration: 400.ms,
                                      )
                                      .slideX(
                                        begin: 0.1,
                                        end: 0,
                                        curve: Curves.easeOutCubic,
                                      );
                                }),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    elevation: 8,
                                    shadowColor: const Color(
                                      0xFF2563EB,
                                    ).withValues(alpha: 0.24),
                                  ),
                                  onPressed: _showAddDialog,
                                  icon: const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 22,
                                  ),
                                  label: const Text(
                                    'Cari Teman Baru',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                    // Tab 2: Permintaan (Pending Requests)
                    _pendingRequests.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(26),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF2563EB,
                                        ).withValues(alpha: 0.10),
                                        blurRadius: 26,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: const BoxDecoration(
                                      color: AppColors.actionBgLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.inbox_outlined,
                                      size: 36,
                                      color: AppColors.secondaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  'Tidak ada permintaan',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryNavy,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Permintaan pertemanan akan muncul di sini.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                            itemCount: _pendingRequests.length,
                            itemBuilder: (context, index) {
                              final request = _pendingRequests[index];
                              return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardWhite,
                                      border: Border.all(
                                        color: AppColors.secondaryBlue
                                            .withValues(alpha: 0.3),
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 16,
                                              backgroundColor: AppColors
                                                  .secondaryBlue
                                                  .withValues(alpha: 0.1),
                                              child: Text(
                                                request.senderName[0]
                                                    .toUpperCase(),
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.secondaryBlue,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                '${request.senderName} ingin menjadi teman',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.textMuted,
                                              ),
                                              onPressed: () =>
                                                  _declineRequest(request.id),
                                              child: const Text('Tolak'),
                                            ),
                                            const SizedBox(width: 8),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.secondaryBlue,
                                              ),
                                              onPressed: () =>
                                                  _acceptRequest(request.id),
                                              child: const Text('Terima'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                  .animate()
                                  .fadeIn(
                                    delay: (50 * index).ms,
                                    duration: 400.ms,
                                  )
                                  .slideX(
                                    begin: 0.1,
                                    end: 0,
                                    curve: Curves.easeOutCubic,
                                  );
                            },
                          ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendSearchState extends StatelessWidget {
  const _FriendSearchState({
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

class _FriendListTile extends StatelessWidget {
  const _FriendListTile({required this.friend, required this.onRemove});

  final Participant friend;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final username = friend.username ?? friend.id;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.actionBgLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                friend.name.isEmpty ? 'S' : friend.name[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.secondaryBlue,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friend.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '@$username',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 132),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.bgSoftGray,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.more_horiz_rounded,
                color: AppColors.primaryNavy,
                size: 20,
              ),
            ),
            onSelected: (value) {
              if (value == 'remove') onRemove();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'remove', child: Text('Hapus teman')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab({
    required this.email,
    required this.username,
    required this.userId,
    required this.onLogout,
  });

  final String email;
  final String username;
  final String userId;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUsername = username.isNotEmpty && username != '-';

    return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Profil',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.05),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: AppColors.actionBgLight,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.secondaryBlue.withValues(
                                  alpha: 0.18,
                                ),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: AppColors.secondaryBlue,
                              size: 42,
                            ),
                          ),
                          Positioned(
                            right: -2,
                            bottom: 6,
                            child: GestureDetector(
                              onTap: () => Navigator.pushNamed(
                                context,
                                RouteNames.editProfile,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryBlue,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        hasUsername ? '@$username' : 'User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.05),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.fingerprint,
                              color: AppColors.secondaryBlue,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'ID: $userId',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: userId),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('ID disalin ke clipboard!'),
                                      duration: Duration(seconds: 2),
                                      backgroundColor: AppColors.primaryNavy,
                                    ),
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(100),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.actionBgLight,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: AppColors.secondaryBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _ProfileMenuButton(
                  icon: Icons.edit_outlined,
                  title: 'Edit Profil',
                  subtitle: 'Ubah username, email & password',
                  onTap: () =>
                      Navigator.pushNamed(context, RouteNames.editProfile),
                ),
                const SizedBox(height: 12),
                _ProfileMenuButton(
                  icon: Icons.delete_outline,
                  title: 'Hapus Akun',
                  subtitle: 'Hapus akun dan semua data',
                  isDestructive: true,
                  onTap: () => _showDeleteConfirmation(context, ref),
                ),
                const SizedBox(height: 26),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.secondaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    side: BorderSide(
                      color: AppColors.secondaryBlue.withValues(alpha: 0.55),
                      width: 1,
                    ),
                  ),
                  onPressed: () async => onLogout(),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic);
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Akun'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus akun ini secara permanen? Semua data pengeluaran dan teman Anda akan hilang dan tidak dapat dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // close dialog
              try {
                await ref.read(authControllerProvider.notifier).deleteAccount();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, RouteNames.login);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text(
              'Hapus Permanen',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuButton extends StatelessWidget {
  const _ProfileMenuButton({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDestructive
                    ? Colors.red.withValues(alpha: 0.1)
                    : AppColors.actionBgLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isDestructive ? Colors.red : AppColors.secondaryBlue,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isDestructive ? Colors.red : AppColors.textDark,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDestructive
                            ? Colors.red.withValues(alpha: 0.6)
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: isDestructive ? Colors.red : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
