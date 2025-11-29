import 'dart:async';
import 'package:flutter/services.dart';

class NativeChannelService {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.example.employee/location',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.example.employee/location_stream',
  );

  Stream<Map<String, dynamic>>? _locationStream;

  Future<void> startBackgroundService() async {
    try {
      await _methodChannel.invokeMethod('startBackgroundService');
    } on PlatformException catch (e) {
      print('Failed to start background service: ${e.message}');
    }
  }

  Future<void> stopBackgroundService() async {
    try {
      await _methodChannel.invokeMethod('stopBackgroundService');
    } on PlatformException catch (e) {
      print('Failed to stop background service: ${e.message}');
    }
  }

  Future<Map<String, dynamic>?> getCurrentLocation() async {
    try {
      final result = await _methodChannel.invokeMethod('getCurrentLocation');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      print('Failed to get current location: ${e.message}');
      return null;
    }
  }

  Stream<Map<String, dynamic>> getLocationStream() {
    _locationStream ??= _eventChannel.receiveBroadcastStream().map((event) {
      return Map<String, dynamic>.from(event);
    });
    return _locationStream!;
  }
}
