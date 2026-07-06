
import 'package:flutter/material.dart';
import '../models/message_model.dart';
import 'database_helper.dart';

class ChatService extends ChangeNotifier {
  List<Message> _messages = [];
  bool _isLoading = false;

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;

  Future<void> loadMessages(String currentUserId, String otherUserId) async {
    _isLoading = true;
    notifyListeners();

    _messages = await DatabaseHelper.instance.getMessages(currentUserId, otherUserId);
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> sendMessage(String senderId, String receiverId, String content) async {
    final newMessage = Message(
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      timestamp: DateTime.now(),
      isRead: false,
    );

    // Optimistic UI update
    _messages.add(newMessage);
    notifyListeners();

    final success = await DatabaseHelper.instance.sendMessage(newMessage);
    if (!success) {
      // Revert if failed (optional, but good practice)
      _messages.remove(newMessage);
      notifyListeners();
      // Show error handling here ideally
    } else {
      // Simulate reply from bot/doctor if needed
      if (receiverId == 'AI_BOT') {
        await _simulateBotReply(senderId);
      }
    }
  }

  Future<void> _simulateBotReply(String userId) async {
    await Future.delayed(const Duration(seconds: 1));
    final reply = Message(
      senderId: 'AI_BOT',
      receiverId: userId,
      content: "I'm the HealthFlow AI. How can I assist you today?",
      timestamp: DateTime.now(),
    );
     _messages.add(reply);
    notifyListeners();
  }
}
