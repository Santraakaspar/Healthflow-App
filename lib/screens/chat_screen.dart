
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart'; // Ensure created
import '../services/database_helper.dart'; // Add this for chat logic
import '../services/nutrition_service.dart'; // For recipes
import '../models/message_model.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart'; // For YouTube links
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

class ChatScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final bool isBot;

  const ChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.isBot = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _pollingTimer;
  List<Message> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadMessages();
    
    // Poll for new messages every 3 seconds (simple real-time simulation)
    if (!widget.isBot) {
      _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) => _loadMessages());
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser == null) return;

    final db = DatabaseHelper.instance;
    final msgs = await db.getMessages(auth.currentUser!.id, widget.otherUserId);
    
    if (mounted) {
       setState(() {
         _messages = msgs;
       });
       // Auto-scroll logic if needed
    }
  }
  
  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser == null) return;
    
    final content = _messageController.text.trim();
    _messageController.clear();
    
    final db = DatabaseHelper.instance;
    final msg = Message(
      senderId: auth.currentUser!.id,
      receiverId: widget.otherUserId,
      content: content,
      timestamp: DateTime.now(),
      isRead: false,
    );
    
    await db.sendMessage(msg);
    _loadMessages(); // Refresh UI
    
    // Simulate Bot Response if it's a bot
    if (widget.isBot) {
       _handleBotResponse(content, auth.currentUser!.id);
    }
  }

  Future<void> _handleBotResponse(String content, String userId) async {
      final db = DatabaseHelper.instance;
      final botResponseText = await _getBotResponse(content, userId);
      
      // Simulate network delay
      await Future.delayed(const Duration(seconds: 1));

      final reply = Message(
        senderId: widget.otherUserId, // Bot ID
        receiverId: userId,
        content: botResponseText,
        timestamp: DateTime.now(),
        isRead: false,
      );
      await db.sendMessage(reply);
      _loadMessages();
  }

  Future<void> _pickFile() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opening file picker...'), duration: Duration(seconds: 1)),
      );

      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: true, // Important for Web
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final auth = Provider.of<AuthService>(context, listen: false);
        if (auth.currentUser == null) return;

        final db = DatabaseHelper.instance;
        
        final msg = Message(
          senderId: auth.currentUser!.id,
          receiverId: widget.otherUserId,
          content: 'Sent a file: ${file.name}',
          timestamp: DateTime.now(),
          isRead: false,
          attachmentPath: file.name,
          attachmentType: _getAttachmentType(file.extension),
        );

        await db.sendMessage(msg);
        _loadMessages();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('File ${file.name} uploaded successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('File picking error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open file picker: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getAttachmentType(String? ext) {
    if (ext == null) return 'other';
    ext = ext.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) return 'image';
    if (ext == 'pdf') return 'pdf';
    return 'other';
  }

  Future<String> _getBotResponse(String input, String userId) async {
    input = input.toLowerCase();
    
    // Broader keyword matching including typos
    final recipeKeywords = ['recipe', 'receipe', 'recipie', 'recip', 'food', 'diet', 'meal', 'eat', 'cook', 'dinner', 'lunch', 'breakfast', 'hungry'];
    bool isRecipeRequest = recipeKeywords.any((word) => input.contains(word));

    if (isRecipeRequest) {
       // Fetch vitals
       final vitals = await DatabaseHelper.instance.getLatestVitals(userId);
       
       if (vitals == null) {
          return "I need your latest vitals to recommend appropriate recipes. Please record them in the dashboard first!";
       }
       
       double bmi = 0.0;
       if (vitals.bmi > 0) {
           bmi = vitals.bmi;
       } else if (vitals.height > 0 && vitals.weight > 0) {
           double h = vitals.height / 100;
           bmi = vitals.weight / (h * h);
       }

       final recommendation = NutritionService.analyzeVitals(
            bloodPressureSystolic: vitals.systolic,
            bloodPressureDiastolic: vitals.diastolic,
            bloodSugar: vitals.bloodSugar,
            heartRate: vitals.heartRate,
            bmi: bmi,
            cholesterol: vitals.cholesterol,
            spo2: vitals.spo2,
       );
          
       if (recommendation.recipes.isEmpty) {
          return "Your vitals are excellent! 🌟\n\nYou don't have any specific dietary restrictions. Enjoy a balanced diet with plenty of whole foods, fruits, and vegetables.";
       }
          
       StringBuffer sb = StringBuffer();
       sb.writeln("Based on your health profile (${recommendation.condition}), here are some recommended recipes:");
       sb.writeln("");
       for (var recipe in recommendation.recipes) {
          sb.writeln("🍽️ ${recipe.name}");
          sb.writeln("   ${recipe.description}");
          sb.writeln("   Watch Video: ${recipe.youtubeUrl}");
          sb.writeln("");
       }
       sb.writeln("Enjoy your healthy meal! 😋");
       return sb.toString();
    }

    if (input.contains('hello') || input.contains('hi') || input.contains('hey')) {
      return "Hi there! 👋 I'm your HealthBot.\n\nI can suggest healthy recipes customized to your vitals. Try asking 'What should I eat?' or 'Healthy dinner ideas'.";
    }
    
    if (input.contains('fever') || input.contains('temperature')) {
        return "If you have a fever, please monitor your temperature. \n\n• 98.6°F (37°C) is normal.\n• Above 100.4°F (38°C) is a fever.\n\nIf it exceeds 102°F (38.9°C), please consult a doctor immediately.";
    }
    
    if (input.contains('appointment') || input.contains('book')) {
        return "You can book an appointment directly from your Dashboard home screen.";
    }
    
    if (input.contains('thank')) {
        return "You're welcome! Stay healthy! 💙";
    }
    
    if (input.contains('bye')) {
      return "Goodbye! Take care of yourself. 👋";
    }

    // Default conversational fallback
    return "I'm listening! You can ask me for 'recipes', 'health advice', or check your 'vitals'. How can I help you right now?";
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final languageService = Provider.of<LanguageService>(context);
    final isMe = (String id) => id == auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: widget.isBot ? Colors.green[100] : Colors.blue[100],
              child: Icon(
                widget.isBot ? Icons.smart_toy : Icons.person,
                color: widget.isBot ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.otherUserName, style: const TextStyle(fontSize: 16)),
                if (!widget.isBot)
                  Text(languageService.t('online'), style: const TextStyle(fontSize: 12, color: Colors.green)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final bool myMsg = isMe(message.senderId);

                return Align(
                  alignment: myMsg ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: myMsg ? Colors.blue : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: myMsg ? const Radius.circular(12) : Radius.zero,
                        bottomRight: myMsg ? Radius.zero : const Radius.circular(12),
                      ),
                    ),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.attachmentPath != null)
                           _buildAttachmentPreview(message),
                        _buildMessageContent(message.content, myMsg),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Text(
                            _formatTime(message.timestamp),
                            style: TextStyle(
                              color: myMsg ? Colors.white70 : Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          _buildInputArea(languageService),
        ],
      ),
    );
  }
  
  Widget _buildMessageContent(String content, bool isMe) {
    if (!content.contains('http')) {
        return Text(
          content,
          style: TextStyle(
            color: isMe ? Colors.white : Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
          ),
        );
    }
  
    // Simple naive link detection and highlighting
    List<InlineSpan> spans = [];
    final words = content.split(RegExp(r'(\s|\n)'));
    
    for (var word in words) {
        if (word.startsWith('http://') || word.startsWith('https://')) {
            spans.add(WidgetSpan(
                child: GestureDetector(
                    onTap: () async {
                        final Uri url = Uri.parse(word);
                        if (await canLaunchUrl(url)) {
                            await launchUrl(url);
                        } else {
                            // Try generic launch
                             await launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                    },
                    child: Text(
                        word,
                        style: TextStyle(
                            color: isMe ? Colors.white : Colors.blue,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.bold,
                        ),
                    ),
                ),
            ));
        } else {
            spans.add(TextSpan(
                text: '$word ',
                style: TextStyle(
                    color: isMe ? Colors.white : Theme.of(context).colorScheme.onSurface,
                    fontSize: 16,
                ),
            ));
        }
    }
    
    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildAttachmentPreview(Message message) {
    IconData icon;
    Color color;
    
    switch (message.attachmentType) {
      case 'image':
        icon = Icons.image;
        color = Colors.orange;
        break;
      case 'pdf':
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        break;
      default:
        icon = Icons.insert_drive_file;
        color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message.attachmentPath ?? 'File',
              style: const TextStyle(color: Colors.white, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.download, color: Colors.white, size: 16),
        ],
      ),
    );
  }

  Widget _buildInputArea(LanguageService lang) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
           BoxShadow(
              color: Colors.black.withOpacity(0.05),
              offset: const Offset(0, -2),
              blurRadius: 5,
           ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.attach_file, color: Colors.blue), 
              onPressed: _pickFile,
              tooltip: 'Attach File',
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: lang.t('typeMessage'),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send, color: Colors.blue),
              onPressed: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return "${time.hour}:${time.minute.toString().padLeft(2, '0')}";
  }
}
