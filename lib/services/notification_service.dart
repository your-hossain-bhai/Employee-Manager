import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  FlutterLocalNotificationsPlugin? _localNotifications;

  Future<void> initialize() async {
    await _requestPermissions();
    await _setupLocalNotifications();
    await _setupFirebaseMessaging();
  }

  Future<void> _requestPermissions() async {
    // Request notification permissions
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Get FCM token and save to user profile
    final token = await _messaging.getToken();
    if (token != null) {
      await _saveTokenToFirestore(token);
    }

    // Listen for token updates
    _messaging.onTokenRefresh.listen(_saveTokenToFirestore);
  }

  Future<void> _setupLocalNotifications() async {
    _localNotifications = FlutterLocalNotificationsPlugin();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications?.initialize(settings);
  }

  Future<void> _setupFirebaseMessaging() async {
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle message opened app
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).update({
        'fcmToken': token,
        'tokenUpdatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    await _showLocalNotification(
      message.notification?.title ?? 'Notification',
      message.notification?.body ?? '',
      message.data,
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    // Handle navigation based on message data
    print('Message opened: ${message.data}');
  }

  Future<void> _showLocalNotification(
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    const androidDetails = AndroidNotificationDetails(
      'default_channel',
      'Default Channel',
      channelDescription: 'Default notification channel',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications?.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: data.toString(),
    );
  }

  // Public methods
  Future<void> sendNotificationToUser(
    String userId,
    String title,
    String body,
    Map<String, dynamic>? data,
  ) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final token = userDoc.data()?['fcmToken'];

      if (token != null) {
        // In a real implementation, you'd send this via Firebase Cloud Functions
        // For now, we'll just show a local notification if it's the current user
        final currentUser = _auth.currentUser;
        if (currentUser != null && currentUser.uid == userId) {
          await _showLocalNotification(title, body, data ?? {});
        }
      }
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  Future<void> sendNotificationToRole(
    String role,
    String title,
    String body,
    Map<String, dynamic>? data,
  ) async {
    try {
      final usersQuery = await _firestore
          .collection('users')
          .where('role', isEqualTo: role)
          .get();

      for (var userDoc in usersQuery.docs) {
        await sendNotificationToUser(userDoc.id, title, body, data);
      }
    } catch (e) {
      print('Error sending notification to role: $e');
    }
  }

  Future<void> sendGeofenceAlert(
    String employeeId,
    String employeeName,
    String action,
    String areaName,
  ) async {
    final title = 'Employee Alert';
    final body = '$employeeName has $action the $areaName';

    await sendNotificationToRole('owner', title, body, {
      'type': 'geofence_alert',
      'employeeId': employeeId,
      'action': action,
      'areaName': areaName,
    });
  }

  Future<void> sendJobAlert(
    String employeeId,
    String employeeName,
    String jobTitle,
    String status,
  ) async {
    final title = 'Job Update';
    final body = '$employeeName: $jobTitle - $status';

    await sendNotificationToRole('owner', title, body, {
      'type': 'job_alert',
      'employeeId': employeeId,
      'jobTitle': jobTitle,
      'status': status,
    });
  }
}

// Background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Handling background message: ${message.messageId}');
}
