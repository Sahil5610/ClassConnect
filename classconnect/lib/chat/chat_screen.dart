import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _purple = Color.fromARGB(255, 124, 92, 191);
const _darkPurple = Color.fromARGB(255, 113, 68, 192);
const _bg = Color(0xFFF4F8FB);

class ChatScreen extends StatelessWidget {
  final String role;
  const ChatScreen({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    return role == 'student' ? const _TeacherListScreen() : const _TeacherInboxScreen();
  }
}

// ─── Student: list of registered teachers ─────────────────────────────────────
class _TeacherListScreen extends StatelessWidget {
  const _TeacherListScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(context, "Chat 💬", "Chat with Teachers"),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'faculty')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: _purple));
                }
                final teachers = snapshot.data?.docs ?? [];
                if (teachers.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_off, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No teachers registered yet.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: teachers.length,
                  itemBuilder: (context, i) {
                    final data = teachers[i].data() as Map<String, dynamic>;
                    final name = (data['name'] as String?)?.trim().isNotEmpty == true ? data['name'] as String : 'Teacher';
                    final subject = (data['subject'] as String?) ?? '';
                    final designation = (data['designation'] as String?) ?? '';
                    final email = (data['email'] as String?) ?? '';
                    final teacherUid = teachers[i].id;
                    return _TeacherCard(
                      name: name,
                      designation: designation,
                      subject: subject,
                      email: email,
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => _ChatRoomScreen(otherUid: teacherUid, otherName: name),
                      )),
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

// ─── Faculty: inbox ────────────────────────────────────────────────────────────
class _TeacherInboxScreen extends StatelessWidget {
  const _TeacherInboxScreen();

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(context, "Chat 💬", "Student Messages"),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .where('teacherUid', isEqualTo: myUid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _purple));
                final chats = snapshot.data!.docs;
                if (chats.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No messages yet.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: chats.length,
                  itemBuilder: (context, i) {
                    final data = chats[i].data() as Map<String, dynamic>;
                    final studentName = (data['studentName'] as String?) ?? 'Student';
                    final studentUid = (data['studentUid'] as String?) ?? '';
                    final lastMsg = (data['lastMessage'] as String?) ?? '';
                    return _UserTile(
                      name: studentName,
                      subtitle: lastMsg,
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => _ChatRoomScreen(otherUid: studentUid, otherName: studentName),
                      )),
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

// ─── Chat room ─────────────────────────────────────────────────────────────────
class _ChatRoomScreen extends StatefulWidget {
  final String otherUid;
  final String otherName;
  const _ChatRoomScreen({required this.otherUid, required this.otherName});

  @override
  State<_ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<_ChatRoomScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _me = FirebaseAuth.instance.currentUser!;

  String get _chatId {
    final ids = [_me.uid, widget.otherUid]..sort();
    return ids.join('_');
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final batch = FirebaseFirestore.instance.batch();
    final msgRef = FirebaseFirestore.instance.collection('chats').doc(_chatId).collection('messages').doc();
    batch.set(msgRef, {'text': text, 'senderUid': _me.uid, 'timestamp': FieldValue.serverTimestamp()});
    final chatRef = FirebaseFirestore.instance.collection('chats').doc(_chatId);
    batch.set(chatRef, {
      'studentUid': _me.uid,
      'studentName': _me.displayName ?? 'Student',
      'teacherUid': widget.otherUid,
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(8, 50, 20, 16),
            decoration: const BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white24,
                  child: Text(widget.otherName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                const SizedBox(width: 10),
                Text(widget.otherName, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('chats').doc(_chatId).collection('messages').orderBy('timestamp').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _purple));
                final msgs = snapshot.data!.docs;
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final data = msgs[i].data() as Map<String, dynamic>;
                    final isMe = data['senderUid'] == _me.uid;
                    final ts = data['timestamp'] as Timestamp?;
                    final time = ts != null ? _fmt(ts.toDate()) : '';
                    return _Bubble(text: data['text'] ?? '', isMe: isMe, time: time);
                  },
                );
              },
            ),
          ),
          _InputBar(controller: _controller, onSend: _send),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}

// ─── Widgets ───────────────────────────────────────────────────────────────────

Widget _buildHeader(BuildContext context, String subtitle, String title) {
  return Container(
    padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
    decoration: const BoxDecoration(
      color: _purple,
      borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
    ),
    child: Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    ),
  );
}

class _TeacherCard extends StatelessWidget {
  final String name, designation, subject, email;
  final VoidCallback onTap;
  const _TeacherCard({required this.name, required this.designation, required this.subject, required this.email, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: _purple.withOpacity(0.15),
              child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _darkPurple)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                  if (designation.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [const Icon(Icons.badge_outlined, size: 13, color: Colors.grey), const SizedBox(width: 4), Text(designation, style: const TextStyle(fontSize: 12, color: Colors.grey))]),
                  ],
                  if (subject.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [const Icon(Icons.menu_book_outlined, size: 13, color: _purple), const SizedBox(width: 4), Text(subject, style: const TextStyle(fontSize: 12, color: _purple, fontWeight: FontWeight.w500))]),
                  ],
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.email_outlined, size: 13, color: Colors.grey), const SizedBox(width: 4),
                      Expanded(child: Text(email, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey))),
                    ]),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chat_bubble_outline, color: _purple),
          ],
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final String name, subtitle;
  final VoidCallback onTap;
  const _UserTile({required this.name, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: _purple,
          child: Text(name[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle.isNotEmpty ? Text(subtitle, style: const TextStyle(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis) : null,
        trailing: const Icon(Icons.chevron_right, color: _purple),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text, time;
  final bool isMe;
  const _Bubble({required this.text, required this.isMe, required this.time});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          color: isMe ? _purple : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(text, style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 15)),
            const SizedBox(height: 4),
            Text(time, style: TextStyle(color: isMe ? Colors.white60 : Colors.black38, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _InputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                filled: true,
                fillColor: _bg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onSend,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(color: _purple, shape: BoxShape.circle),
              child: const Icon(Icons.send, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
