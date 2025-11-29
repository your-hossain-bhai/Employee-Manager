import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AssignJobPage extends StatefulWidget {
  @override
  _AssignJobPageState createState() => _AssignJobPageState();
}

class _AssignJobPageState extends State<AssignJobPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedEmployeeId;

  Future<void> _assignJob() async {
    if (_selectedEmployeeId == null) return;
    await FirebaseFirestore.instance.collection('jobs').add({
      'title': _titleController.text,
      'description': _descriptionController.text,
      'employeeId': _selectedEmployeeId,
      'status': 'Pending',
      'assignedAt': FieldValue.serverTimestamp(),
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Assign Job')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(labelText: 'Job Title'),
            ),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(labelText: 'Description'),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('employees')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return CircularProgressIndicator();
                return DropdownButton<String>(
                  value: _selectedEmployeeId,
                  hint: Text('Select Employee'),
                  items: snapshot.data!.docs.map((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(data['name']),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setState(() => _selectedEmployeeId = value),
                );
              },
            ),
            ElevatedButton(onPressed: _assignJob, child: Text('Assign')),
          ],
        ),
      ),
    );
  }
}
