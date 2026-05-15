import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; 
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; 
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // <--- THÊM THƯ VIỆN LOCAL NOTI
import 'firebase_options.dart';

import 'screens/splash_screen.dart'; 

// --- KHỞI TẠO CÔNG CỤ HIỂN THỊ THÔNG BÁO GIẢ LẬP ---
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(); 
  debugPrint("🔔 Đã nhận một thông báo chạy ngầm: ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // --- CÀI ĐẶT LOCAL NOTIFICATION CHO ANDROID ---
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
  
  // --- ĐÃ FIX: Đổi 'initializationSettings:' thành 'settings:' theo luật mới ---
  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings, 
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Katinat App',
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xFF1A3C40),
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
      ),
      home: const SplashScreen(), 
    );
  }
}