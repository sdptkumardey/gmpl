import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'screen/login_screen.dart';
import 'screen/welcome_screen.dart';

/// Global navigator key so we can navigate from notification callbacks.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Local notifications plugin
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

/// Handle background messages
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔔 [background] ${message.messageId} ${message.notification?.title}');
}

/// Ask for permissions (iOS & Android 13+)
Future<void> _requestPermissions() async {
  // iOS
  NotificationSettings settings =
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  print('👍 Notification permission (iOS): ${settings.authorizationStatus}');

  // Android 13+
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
    print('👍 Notification permission (Android)');
  }
}

/// Handle taps / payload navigation
void _handleNotificationNavigation(Map<String, dynamic> data) {
  // Here you can read data['screen'] or whatever you send in `data`.
  // For now, always go to WelcomeScreen:
  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => WelcomeScreen()),
        (_) => false,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1️⃣ Init Firebase
  await Firebase.initializeApp();

  // 2️⃣ Register background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 3️⃣ Init flutter_local_notifications
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  final initSettings = InitializationSettings(android: androidInit);
  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse resp) {
      if (resp.payload != null) {
        final data = jsonDecode(resp.payload!);
        _handleNotificationNavigation(data);
      }
    },
  );

  // 4️⃣ Request notification permissions
  await _requestPermissions();

  // 5️⃣ Subscribe to “all” topic
  await FirebaseMessaging.instance.subscribeToTopic('all');

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    // 6️⃣ Foreground message handler
    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      final notif = msg.notification;
      final android = msg.notification?.android;
      print('🔔 [foreground] ${msg.messageId} ${notif?.title}');
      if (notif != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notif.hashCode,
          notif.title,
          notif.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              channelDescription: 'Used for all important notifications',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          payload: jsonEncode(msg.data),
        );
      }
    });

    // 7️⃣ When app opened from background via tap
    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      print('🚀 [opened app] ${msg.messageId}');
      _handleNotificationNavigation(msg.data);
    });

    // 8️⃣ When app is killed and opened by tapping notification
    FirebaseMessaging.instance.getInitialMessage().then((msg) {
      if (msg != null) {
        print('🔌 [cold start] ${msg.messageId}');
        _handleNotificationNavigation(msg.data);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GMPL App',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      home: const StartupPage(),
    );
  }
}

class StartupPage extends StatefulWidget {
  const StartupPage({super.key});
  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) =>
            loggedIn ? const WelcomeScreen() : const LoginScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
