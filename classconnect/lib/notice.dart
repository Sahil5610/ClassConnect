import 'package:flutter/material.dart';

class NoticeScreen extends StatelessWidget {
  final List<Map<String, dynamic>> notices = [
    {
      "title": "Exam Schedule Released",
      "description": "Mid-sem exams will start from 20th April.",
      "priority": "High",
      "date": "Apr 4"
    },
    {
      "title": "Hackathon Registration",
      "description": "Register for Innovex before deadline.",
      "priority": "Medium",
      "date": "Apr 3"
    },
    {
      "title": "Holiday Notice",
      "description": "College closed on Friday.",
      "priority": "Low",
      "date": "Apr 2"
    },
  ];

  Color getPriorityColor(String priority) {
    switch (priority) {
      case "High":
        return Colors.red;
      case "Medium":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F8FB),
      appBar: AppBar(
        title: Text("Notices"),
        centerTitle: true,
        backgroundColor: Color(0xFF4A90E2),
        elevation: 0,
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: notices.length,
        itemBuilder: (context, index) {
          final notice = notices[index];

          return Container(
            margin: EdgeInsets.only(bottom: 16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // Priority Indicator
                Container(
                  width: 6,
                  height: 80,
                  decoration: BoxDecoration(
                    color: getPriorityColor(notice["priority"]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // Title + Date
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notice["title"],
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            notice["date"],
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 8),

                      // Description
                      Text(
                        notice["description"],
                        style: TextStyle(
                          color: Colors.black54,
                        ),
                      ),

                      SizedBox(height: 12),

                      // Priority Tag
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: getPriorityColor(notice["priority"])
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          notice["priority"],
                          style: TextStyle(
                            color: getPriorityColor(notice["priority"]),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}