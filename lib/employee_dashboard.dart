import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_page.dart';
import 'job_details_page.dart';
import 'proof_upload_page.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/geofence_service.dart';

class EmployeeDashboard extends StatefulWidget {
  @override
  _EmployeeDashboardState createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  List<Map<String, dynamic>> jobs = [];
  final LocationService _locationService = LocationService();
  final NotificationService _notificationService = NotificationService();
  final GeofenceService _geofenceService = GeofenceService();
  bool _isTrackingEnabled = false;

  @override
  void initState() {
    super.initState();
    _fetchJobs();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    await _locationService.initialize();
    await _notificationService.initialize();
    await _geofenceService.initialize();
  }

  Future<void> _fetchJobs() async {
    // Fetch jobs assigned to current employee
    String uid = FirebaseAuth.instance.currentUser!.uid;
    QuerySnapshot snapshot = await FirebaseFirestore.instance
        .collection('jobs')
        .where('employeeId', isEqualTo: uid)
        .get();
    setState(() {
      jobs = snapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  Future<void> _toggleTracking() async {
    if (_isTrackingEnabled) {
      await _locationService.stopTracking();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Location tracking stopped')));
    } else {
      await _locationService.startTracking();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Location tracking started')));
    }

    setState(() {
      _isTrackingEnabled = !_isTrackingEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Employee Dashboard'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () {
              FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => AuthPage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'My Jobs',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: jobs.length,
                itemBuilder: (context, index) {
                  var job = jobs[index];
                  return ListTile(
                    title: Text(job['title'] ?? 'Job'),
                    subtitle: Text('Status: ${job['status']}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    JobDetailsPage(jobId: job['id']),
                              ),
                            );
                          },
                          child: Text('View'),
                        ),
                        if (job['status'] == 'On Duty')
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProofUploadPage(jobId: job['id']),
                                ),
                              );
                            },
                            child: Text('Upload Proof'),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
