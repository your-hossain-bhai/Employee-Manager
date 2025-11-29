import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<Position>? _positionStream;
  bool _isTracking = false;

  // Initialize background service
  Future<void> initialize() async {
    await _requestPermissions();
    await _initializeBackgroundService();
  }

  Future<void> _requestPermissions() async {
    // Request location permissions
    var status = await Permission.location.request();
    if (status.isGranted) {
      // Request background location for Android
      if (await Permission.locationAlways.isDenied) {
        await Permission.locationAlways.request();
      }
    }
  }

  Future<void> _initializeBackgroundService() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'location_channel',
        initialNotificationTitle: 'Employee Tracking',
        initialNotificationContent: 'Tracking your location for work',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    final locationService = LocationService();
    await locationService._startLocationTracking();

    service.on('stopService').listen((event) {
      locationService._stopLocationTracking();
      service.stopSelf();
    });
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  Future<void> _startLocationTracking() async {
    if (_isTracking) return;

    _isTracking = true;

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) async {
            await _saveLocationToFirestore(position);
          },
        );
  }

  Future<void> _stopLocationTracking() async {
    _positionStream?.cancel();
    _isTracking = false;
  }

  Future<void> _saveLocationToFirestore(Position position) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final locationData = {
        'employeeId': user.uid,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'timestamp': FieldValue.serverTimestamp(),
        'accuracy': position.accuracy,
        'speed': position.speed,
        'heading': position.heading,
        'isActive': true,
      };

      await _firestore.collection('employee_locations').add(locationData);
    } catch (e) {
      print('Error saving location: $e');
    }
  }

  // Public methods
  Future<void> startTracking() async {
    final service = FlutterBackgroundService();
    await service.startService();
  }

  Future<void> stopTracking() async {
    final service = FlutterBackgroundService();
    service.invoke('stopService');
    await _stopLocationTracking();
  }

  bool get isTracking => _isTracking;

  // Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  // Get location history for employee
  Stream<QuerySnapshot> getLocationHistory(String employeeId) {
    return _firestore
        .collection('employee_locations')
        .where('employeeId', isEqualTo: employeeId)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots();
  }

  // Get all active employees' latest locations
  Stream<QuerySnapshot> getAllActiveLocations() {
    return _firestore
        .collection('employee_locations')
        .where('isActive', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}
