import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/app/router/route_names.dart';
import 'package:splitz/app/theme/app_theme.dart';
import 'package:splitz/features/auth/presentation/controllers/auth_controller.dart';
import 'package:splitz/features/auth/presentation/pages/login_page.dart';
import 'package:splitz/features/auth/presentation/pages/register_page.dart';
import 'package:splitz/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:splitz/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:splitz/features/dashboard/presentation/pages/history_detail_page.dart';
import 'package:splitz/features/dashboard/presentation/pages/monthly_summary_page.dart';
import 'package:splitz/features/receipt_scanner/presentation/pages/receipt_scanner_page.dart';
import 'package:splitz/features/receipt_scanner/presentation/pages/manual_entry_page.dart';
import 'package:splitz/features/receipt_scanner/presentation/pages/receipt_verify_page.dart';
import 'package:splitz/features/share_invoice/presentation/pages/split_summary_page.dart';
import 'package:splitz/features/split_bill/presentation/pages/split_assignment_page.dart';

class SplitzApp extends ConsumerStatefulWidget {
  const SplitzApp({super.key});

  @override
  ConsumerState<SplitzApp> createState() => _SplitzAppState();
}

class _SplitzAppState extends ConsumerState<SplitzApp> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      ref.read(authControllerProvider.notifier).initializeSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final home = authState.isInitializing
        ? const _AuthLoadingPage()
        : (authState.isAuthenticated ? const DashboardPage() : const LoginPage());
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Splitz',
      theme: AppTheme.light(),
      home: home,
      routes: <String, WidgetBuilder>{
        RouteNames.login: (_) => const LoginPage(),
        RouteNames.register: (_) => const RegisterPage(),
        RouteNames.forgotPassword: (_) => const ForgotPasswordPage(),
        RouteNames.editProfile: (_) => const EditProfilePage(),
        RouteNames.dashboard: (_) => const DashboardPage(),
        RouteNames.scanner: (_) => const ReceiptScannerPage(),
        RouteNames.manualEntry: (_) => const ManualEntryPage(),
        RouteNames.verify: (_) => const ReceiptVerifyPage(),
        RouteNames.splitAssign: (_) => const SplitAssignmentPage(),
        RouteNames.splitSummary: (_) => const SplitSummaryPage(),
        RouteNames.monthlySummary: (_) => const MonthlySummaryPage(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == RouteNames.historyDetail) {
          final entry = settings.arguments as BillHistoryEntry;
          return MaterialPageRoute(
            builder: (_) => HistoryDetailPage(entry: entry),
          );
        }
        return null;
      },
    );
  }
}

class _AuthLoadingPage extends StatelessWidget {
  const _AuthLoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
