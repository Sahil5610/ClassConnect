import 'package:classconnect/lost&found/lost_post.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class LostFoundScreen extends StatelessWidget {
  const LostFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            "Lost & Found",
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color.fromARGB(255, 113, 68, 192),
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          bottom: TabBar(
            tabs: const [
              Tab(text: "Lost Items"),
              Tab(text: "Found Items"),
            ],
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
          ),
        ),
        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddLostFoundPost()),
            );
          },
        ),
        body: const TabBarView(
          children: [
            _PostList(type: "lost"),
            _PostList(type: "found"),
          ],
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// 📞 CALL FUNCTION
////////////////////////////////////////////////////////////
Future<void> _makePhoneCall(String phoneNumber) async {
  final Uri url = Uri(scheme: 'tel', path: phoneNumber);
  if (await canLaunchUrl(url)) {
    await launchUrl(url);
  } else {
    throw 'Could not launch $url';
  }
}

////////////////////////////////////////////////////////////
/// 💬 WHATSAPP FUNCTION
////////////////////////////////////////////////////////////
Future<void> _openWhatsApp(String phone) async {
  final Uri url = Uri.parse("https://wa.me/91$phone"); // India code
  if (await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } else {
    throw "WhatsApp not installed";
  }
}

////////////////////////////////////////////////////////////
/// LOST ITEMS DATA
////////////////////////////////////////////////////////////
final List<Map<String, String>> lostPosts = [
  {
    "title": "Black Wallet",
    "desc": "Lost near library yesterday evening.",
    "location": "Library",
    "phone": "9876543210",
    "image": "assets/black_wallet.jpeg",
  },
  {
    "title": "Blue Backpack",
    "desc": "Lost during bus travel.",
    "location": "Bus Stop",
    "phone": "9988776655",
    "image": "assets/bag.jpeg",
  },
  {
    "title": "Watch",
    "desc": "Lost in gym area.",
    "location": "Gym",
    "phone": "9345678123",
    "image": "assets/key.jpeg",
  },
];

////////////////////////////////////////////////////////////
/// FOUND ITEMS DATA
////////////////////////////////////////////////////////////
final List<Map<String, String>> foundPosts = [
  {
    "title": "iPhone 13",
    "desc": "Found in college canteen.",
    "location": "Canteen",
    "phone": "9123456780",
    "image": "assets/black_wallet.jpeg",
  },
  {
    "title": "Keys Set",
    "desc": "Found near parking area.",
    "location": "Parking",
    "phone": "9090909090",
    "image": "assets/key.jpeg",
  },
];

////////////////////////////////////////////////////////////
/// LIST VIEW
////////////////////////////////////////////////////////////
class _PostList extends StatelessWidget {
  final String type;
  const _PostList({required this.type});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lost_found')
          .where('type', isEqualTo: type)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty)
          return const Center(
            child: Text("No posts yet", style: TextStyle(color: Colors.grey)),
          );
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final post = docs[index].data() as Map<String, dynamic>;
            return _PostCard(
              title: post['title'] ?? '',
              desc: post['desc'] ?? '',
              location: post['location'] ?? '',
              phone: post['phone'] ?? '',
            );
          },
        );
      },
    );
  }
}

////////////////////////////////////////////////////////////
/// POST CARD
////////////////////////////////////////////////////////////
class _PostCard extends StatelessWidget {
  final String title, desc, location, phone;

  const _PostCard({
    required this.title,
    required this.desc,
    required this.location,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black26,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(desc, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_on, size: 18, color: Colors.grey),
                const SizedBox(width: 4),
                Text(location),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                GestureDetector(
                  onTap: () => _makePhoneCall(phone),
                  child: Row(
                    children: [
                      const Icon(Icons.phone, size: 18, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        phone,
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: () => _openWhatsApp(phone),
                  child: const Row(
                    children: [
                      Icon(Icons.chat, size: 20, color: Colors.green),
                      SizedBox(width: 4),
                      Text(
                        "WhatsApp",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
