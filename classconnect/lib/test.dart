import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreTestScreen extends StatefulWidget {
  const FirestoreTestScreen({super.key});

  @override
  State<FirestoreTestScreen> createState() => _FirestoreTestScreenState();
}

class _FirestoreTestScreenState extends State<FirestoreTestScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _nameController = TextEditingController();

  // 🔥 Add Data
  Future<void> addData() async {
    if (_nameController.text.isEmpty) return;

    await _firestore.collection('test').add({
      'name': _nameController.text,
      'time': FieldValue.serverTimestamp(),
    });

    _nameController.clear();
  }

  // 🔥 Fetch Data
  Stream<QuerySnapshot> getData() {
    return _firestore
        .collection('test')
        .orderBy('time', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Firestore Test"),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          // 🔹 Input Field
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: "Enter name",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),

          // 🔹 Button
          ElevatedButton(
            onPressed: addData,
            child: const Text("Add Data"),
          ),

          const SizedBox(height: 10),

          // 🔹 Data List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: getData(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return const Center(child: Text("No data found"));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index];

                    return ListTile(
                      title: Text(data['name'] ?? ''),
                      subtitle: Text(data['time'] != null
                          ? data['time'].toDate().toString()
                          : 'No time'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}