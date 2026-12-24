import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class FCMService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static Future<void> initialize() async {
    try {
      // Notification permission
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Save FCM token
      await saveToken();

      // Listen for token refresh
      _messaging.onTokenRefresh.listen((newToken) {
        saveToken(newToken);
      });

      debugPrint('FCM initialized successfully');
    } catch (e) {
      debugPrint('FCM initialization error: $e');
    }
  }

  static Future<void> saveToken([String? refreshedToken]) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final token =
          refreshedToken ?? await _messaging.getToken();

      if (token == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'fcmToken': token,
      }, SetOptions(merge: true));

      debugPrint('FCM token saved successfully');
    } catch (e) {
      debugPrint('FCM token save error: $e');
    }
  }
}