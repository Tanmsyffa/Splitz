import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/app/app.dart';
import 'package:splitz/app/config/app_config.dart';
import 'package:splitz/core/services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validate();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  if (!kIsWeb) {
    await Firebase.initializeApp();
    await PushNotificationService().init();
  }

  runApp(const ProviderScope(child: SplitzApp()));
}
