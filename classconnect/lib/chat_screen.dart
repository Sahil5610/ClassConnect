// // ignore_for_file: use_build_context_synchronously, deprecated_member_use

// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter_chat_bubble/chat_bubble.dart';
// import 'package:flutter_chat_bubble/clippers/chat_bubble_clipper_5.dart';

// class DocChatScreen extends StatefulWidget {
//   final String doctorEmail;
//   final String doctorName;
//   final String? patientEmail;
//   final String? patientName;

//   const DocChatScreen({
//     super.key,
//     required this.doctorEmail,
//     required this.doctorName,
//     required this.patientEmail,
//     required this.patientName,
//   });

//   @override
//   State<DocChatScreen> createState() => _DocChatScreenState();
// }

// class _DocChatScreenState extends State<DocChatScreen> {
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final TextEditingController _messageController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();

//   bool _isTyping = false;

//   Future<void> sendMessage() async {
//     if (_messageController.text.trim().isEmpty) return;

//     await _firestore.collection('messages').add({
//       'text': _messageController.text.trim(),
//       'senderEmail': widget.patientEmail,
//       'senderName': widget.patientName,
//       'receiverEmail': widget.doctorEmail,
//       'receiverName': widget.doctorName,
//       'timestamp': FieldValue.serverTimestamp(),
//       'read': false,
//     });

//     _messageController.clear();
//     setState(() => _isTyping = false);
//   }

//   Stream<QuerySnapshot> _chatStream() {
//     return _firestore
//         .collection('messages')
//         .orderBy('timestamp', descending: true)
//         .snapshots();
//   }

//   @override
//   Widget build(BuildContext context) {
//     bool isWideScreen = MediaQuery.of(context).size.width > 700;

//     return Scaffold(
//       backgroundColor: Colors.grey[100],
//       body: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
//             child: Row(
//               children: [
//                 IconButton(
//                   icon: const Icon(Icons.arrow_back_ios, color: Colors.teal),
//                   onPressed: () => Navigator.pop(context),
//                 ),
//                 const SizedBox(width: 10),
//                 Text(
//                   "Chat with Dr. ${widget.doctorName}",
//                   style: const TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.teal,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Expanded(child: _buildMessageList()),
//           _buildTypingIndicator(),
//           _buildMessageInput(),
//         ],
//       ),
//     );
//   }

//   Widget _buildMessageList() {
//     return StreamBuilder<QuerySnapshot>(
//       stream: _chatStream(),
//       builder: (context, snapshot) {
//         if (!snapshot.hasData) {
//           return const Center(child: CircularProgressIndicator());
//         }

//         final allMessages = snapshot.data!.docs;

//         final chatMessages = allMessages.where((msg) {
//           final sender = msg['senderEmail'];
//           final receiver = msg['receiverEmail'];
//           return (sender == widget.patientEmail &&
//                   receiver == widget.doctorEmail) ||
//               (sender == widget.doctorEmail &&
//                   receiver == widget.patientEmail);
//         }).toList();

//         if (chatMessages.isEmpty) {
//           return const Center(
//             child: Text(
//               "Say hello to start chatting 👋",
//               style: TextStyle(color: Colors.grey, fontSize: 16),
//             ),
//           );
//         }

//         return ListView.builder(
//           reverse: true,
//           controller: _scrollController,
//           itemCount: chatMessages.length,
//           itemBuilder: (context, index) {
//             final msg = chatMessages[index];
//             final isMe = msg['senderEmail'] == widget.patientEmail;
//             return _buildChatBubble(
//               msg['text'] ?? '',
//               msg['senderName'] ?? 'Unknown',
//               isMe,
//             );
//           },
//         );
//       },
//     );
//   }

//   Widget _buildChatBubble(String text, String senderName, bool isMe) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
//       child: Column(
//         crossAxisAlignment:
//             isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           Padding(
//             padding: const EdgeInsets.only(bottom: 4),
//             child: Text(
//               senderName,
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.bold,
//                 color: isMe ? Colors.teal.shade700 : Colors.black54,
//               ),
//             ),
//           ),
//           ChatBubble(
//             clipper: ChatBubbleClipper5(
//               type: isMe ? BubbleType.sendBubble : BubbleType.receiverBubble,
//             ),
//             alignment: isMe ? Alignment.topRight : Alignment.topLeft,
//             backGroundColor: isMe ? Colors.teal[300]! : Colors.grey[300]!,
//             child: Text(
//               text,
//               style: TextStyle(
//                 color: isMe ? Colors.white : Colors.black87,
//                 fontSize: 16,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTypingIndicator() {
//     if (!_isTyping) return const SizedBox.shrink();
//     return Padding(
//       padding: const EdgeInsets.only(left: 16, bottom: 6),
//       child: Row(
//         children: const [
//           CircleAvatar(radius: 4, backgroundColor: Colors.teal),
//           SizedBox(width: 4),
//           CircleAvatar(radius: 4, backgroundColor: Colors.teal),
//           SizedBox(width: 4),
//           CircleAvatar(radius: 4, backgroundColor: Colors.teal),
//         ],
//       ),
//     );
//   }

//   Widget _buildMessageInput() {
//     return Container(
//       padding: const EdgeInsets.all(10),
//       color: Colors.white,
//       child: Row(
//         children: [
//           Expanded(
//             child: TextField(
//               controller: _messageController,
//               onChanged: (val) =>
//                   setState(() => _isTyping = val.trim().isNotEmpty),
//               decoration: InputDecoration(
//                 hintText: "Type a message...",
//                 filled: true,
//                 fillColor: Colors.grey[100],
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(25),
//                   borderSide: BorderSide.none,
//                 ),
//                 contentPadding:
//                     const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//               ),
//             ),
//           ),
//           const SizedBox(width: 10),
//           CircleAvatar(
//             radius: 25,
//             backgroundColor: Colors.teal,
//             child: IconButton(
//               icon: const Icon(Icons.send, color: Colors.white),
//               onPressed: sendMessage,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
