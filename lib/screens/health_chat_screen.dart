import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:intl/intl.dart';
import '../theme/colors.dart';
import '../widgets/animated_gradient_background.dart';

class HealthChatScreen extends StatefulWidget {
  const HealthChatScreen({super.key});

  @override
  State<HealthChatScreen> createState() => _HealthChatScreenState();
}

class _HealthChatScreenState extends State<HealthChatScreen> {
  final List<types.Message> _messages = [];

  // Create user and bot identities
  final _user = const types.User(id: 'user-id', firstName: 'You');

  final _bot = const types.User(
    id: 'bot-id',
    firstName: 'Health',
    lastName: 'Assistant',
  );

  @override
  void initState() {
    super.initState();
    // Add a welcome message from the bot
    _addBotMessage(
      'Hello! I\'m your health assistant. How can I help you today?',
    );
  }

  void _addMessage(types.Message message) {
    setState(() {
      _messages.insert(0, message);
    });
  }

  void _addBotMessage(String text) {
    final message = types.TextMessage(
      author: _bot,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
    );
    _addMessage(message);
  }

  void _handleSendPressed(types.PartialText message) {
    // Add user message
    final textMessage = types.TextMessage(
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: message.text,
    );
    _addMessage(textMessage);

    // Echo the message back after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      _addBotMessage('You said: "${message.text}"');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Define theme-aware colors
    final userBubbleColor = AppColors.symptomAnalysis;
    final botBubbleColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final inputBackgroundColor = isDark
        ? AppColors.cardDark.withValues(alpha: 0.8)
        : AppColors.cardLight.withValues(alpha: 0.8);
    final textColor = isDark ? Colors.white : Colors.black87;
    final secondaryTextColor = isDark ? Colors.white70 : Colors.black54;
    final inputTextColor = isDark ? Colors.white : Colors.black87;

    return AnimatedGradientBackground(
      isDarkTheme: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_rounded, color: textColor),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Health Chat',
            style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
          ),
        ),
        body: Chat(
          messages: _messages,
          onSendPressed: _handleSendPressed,
          user: _user,
          theme: DefaultChatTheme(
            // Background
            backgroundColor: Colors.transparent,

            // Input field
            inputBackgroundColor: inputBackgroundColor,
            inputTextColor: inputTextColor,
            inputBorderRadius: BorderRadius.circular(24),
            inputPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            inputMargin: const EdgeInsets.all(16),

            // Send button
            sendButtonIcon: Icon(Icons.send_rounded, color: userBubbleColor),

            // Message bubbles
            primaryColor: userBubbleColor,
            secondaryColor: botBubbleColor,

            // Text colors
            sentMessageBodyTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
            receivedMessageBodyTextStyle: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),

            // Timestamps
            sentMessageCaptionTextStyle: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w300,
            ),
            receivedMessageCaptionTextStyle: TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w300,
            ),

            // Message spacing
            messageInsetsVertical: 8,
            messageInsetsHorizontal: 16,
            messageBorderRadius: 20,

            // Avatar
            userAvatarNameColors: [userBubbleColor],

            // Empty state
            emptyChatPlaceholderTextStyle: TextStyle(
              color: secondaryTextColor,
              fontSize: 16,
            ),
          ),
          showUserAvatars: true,
          showUserNames: false,
          dateHeaderThreshold: 86400000, // 1 day in milliseconds
          timeFormat: DateFormat('HH:mm'),
          dateFormat: DateFormat('MMM dd, yyyy'),
        ),
      ),
    );
  }
}
