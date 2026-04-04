import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class IssueDashboardScreen extends StatelessWidget {
  // 🌿 Same theme
  static const Color _bg = Color(0xFF0C110E);
  static const Color _card = Color(0xFF172019);
  static const Color _accent = Color(0xFF4CAF7D);
  static const Color _textPrimary = Color(0xFFE8F0E4);
  static const Color _textSecondary = Color(0xFF6B8C72);
  static const Color _border = Color(0xFF243328);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text("All Issues", style: TextStyle(color: _textPrimary)),
        iconTheme: const IconThemeData(color: _textPrimary),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("issues")
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No issues yet",
                style: TextStyle(color: _textSecondary),
              ),
            );
          }

          final issues = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: issues.length,
            itemBuilder: (context, index) {
              final data = issues[index].data() as Map<String, dynamic>;

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// Title + Priority
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            data['title'] ?? "",
                            style: const TextStyle(
                              color: _textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        _priorityBadge(data['priority']),
                      ],
                    ),

                    const SizedBox(height: 8),

                    /// Description
                    Text(
                      data['description'] ?? "",
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 10),

                    /// Student name + Category + Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _chip(data['category'] ?? ''),
                        _statusBadge(data['status']),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 13,
                          color: _textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          data['studentName'] ?? 'Unknown Student',
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if ((data['studentEmail'] ?? '').isNotEmpty) ...[
                          const Text(
                            '  •  ',
                            style: TextStyle(color: _textSecondary),
                          ),
                          Text(
                            data['studentEmail'],
                            style: const TextStyle(
                              color: _textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _accent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(color: _accent, fontSize: 12)),
    );
  }

  Widget _priorityBadge(String? priority) {
    Color color;

    switch (priority) {
      case "High":
        color = Colors.red;
        break;
      case "Medium":
        color = Colors.orange;
        break;
      default:
        color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(priority ?? "", style: TextStyle(color: color, fontSize: 12)),
    );
  }

  Widget _statusBadge(String? status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.yellow.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status ?? "pending",
        style: const TextStyle(color: Colors.yellow, fontSize: 12),
      ),
    );
  }
}
