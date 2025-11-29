import 'package:flutter/material.dart';
import 'services/native_channel_service.dart';

class LocationTrackingPage extends StatefulWidget {
  @override
  _LocationTrackingPageState createState() => _LocationTrackingPageState();
}

class _LocationTrackingPageState extends State<LocationTrackingPage> {
  final NativeChannelService _nativeChannelService = NativeChannelService();
  Stream<Map<String, dynamic>>? _locationStream;
  List<Map<String, dynamic>> _locationHistory = [];

  @override
  void initState() {
    super.initState();
    _locationStream = _nativeChannelService.getLocationStream();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Location Tracking')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _startTracking,
                  child: Text('Start Tracking'),
                ),
                ElevatedButton(
                  onPressed: _stopTracking,
                  child: Text('Stop Tracking'),
                ),
                ElevatedButton(
                  onPressed: _getCurrentLocation,
                  child: Text('Get Current Location'),
                ),
              ],
            ),
            SizedBox(height: 20),
            Text(
              'Live Location Stream:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: StreamBuilder<Map<String, dynamic>>(
                stream: _locationStream,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    _locationHistory.insert(0, snapshot.data!);
                    if (_locationHistory.length > 10) {
                      _locationHistory = _locationHistory.sublist(0, 10);
                    }
                  }

                  return ListView.builder(
                    itemCount: _locationHistory.length,
                    itemBuilder: (context, index) {
                      final location = _locationHistory[index];
                      return ListTile(
                        title: Text(
                          'Lat: ${location['latitude']?.toStringAsFixed(6)}, Lng: ${location['longitude']?.toStringAsFixed(6)}',
                        ),
                        subtitle: Text(
                          'Time: ${DateTime.fromMillisecondsSinceEpoch(location['timestamp'] ?? 0)}',
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startTracking() async {
    await _nativeChannelService.startBackgroundService();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Background service started')));
  }

  void _stopTracking() async {
    await _nativeChannelService.stopBackgroundService();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Background service stopped')));
  }

  void _getCurrentLocation() async {
    final location = await _nativeChannelService.getCurrentLocation();
    if (location != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Current Location: Lat ${location['latitude']}, Lng ${location['longitude']}',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to get current location')));
    }
  }
}
