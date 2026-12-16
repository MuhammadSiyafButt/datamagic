import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';

/// Chat screen - AI chat in English or Urdu.
///
/// No real AI or API call. Replies are chosen from a small canned list.
/// Supports Urdu: detects Urdu characters and uses TextDirection.rtl for that bubble.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  final _random = math.Random();

  static const List<String> _suggestions = [
    'Which month had highest sales?',
    'Summarize this data',
    'سب سے زیادہ بکنے والی پروڈکٹ کون سی ہے؟',
  ];

  static final List<String> _cannedAnswers = [
    'Based on your data, December had the highest sales with \$2,800.',
    'The top selling product is Laptop Pro with total sales of \$3,400.',
    'Electronics is the leading category with 35% of total sales.',
    'Sales showed a steady upward trend throughout the year, peaking in December.',
    'Your data shows 1,250 total rows across 8 columns.',
    'Would you like to see the raw data table or export the charts?',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isUrduText(String text) {
    return text.codeUnits.any(
      (codeUnit) => codeUnit >= 0x0600 && codeUnit <= 0x06FF,
    );
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isTyping) return;

    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: true,
          isUrdu: _isUrduText(text),
          time: DateTime.now(),
        ),
      );
      _messageController.clear();
      _isTyping = true;
    });

    _scrollToBottom();

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;

      final reply = _cannedAnswers[_random.nextInt(_cannedAnswers.length)];
      setState(() {
        _messages.add(
          _ChatMessage(
            text: reply,
            isUser: false,
            isUrdu: _isUrduText(reply),
            time: DateTime.now(),
          ),
        );
        _isTyping = false;
      });
      _scrollToBottom();
    });
  }

  void _fillSuggestion(String suggestion) {
    _messageController.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
  }

  void _scrollToBottom() {
    // Wait for the new message to be laid out, then scroll to the real end.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _buildMessage(_ChatMessage msg) {
    final bubble = Directionality(
      textDirection: msg.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          gradient: msg.isUser ? kPrimaryGradient : null,
          color: msg.isUser ? null : Colors.white,
          border: msg.isUser ? null : Border.all(color: kBorderColor),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(msg.isUser ? 20 : 5),
            bottomRight: Radius.circular(msg.isUser ? 5 : 20),
          ),
        ),
        child: Text(
          msg.text,
          style: kBodyStyle.copyWith(
            color: msg.isUser ? Colors.white : kTextPrimaryColor,
          ),
        ),
      ),
    );

    final time = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Text(
        _formatTime(msg.time),
        style: kLabelStyle.copyWith(fontSize: 10.5),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: msg.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isUser) ...[const _AiAvatar(), const SizedBox(width: 8)],
          Column(
            crossAxisAlignment: msg.isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [bubble, time],
          ),
        ],
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const _AiAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: kBorderColor),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(5),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: kPrimaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 34,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ask about your data',
              style: kHeadingStyle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Type a question in English or Urdu, or tap one of the '
              'suggestions below.',
              style: kCaptionStyle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'AI chat'),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty && !_isTyping
                ? _buildIntro()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isTyping && index == _messages.length) {
                        return _buildTyping();
                      }
                      return _buildMessage(_messages[index]);
                    },
                  ),
          ),

          // Suggestions
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _chip(_suggestions[i]),
            ),
          ),

          // Input bar
          Container(
            decoration: const BoxDecoration(color: kBackgroundColor),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: kBodyStyle,
                        cursorColor: kPrimaryColor,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Ask a question...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          border: _fieldBorder(),
                          enabledBorder: _fieldBorder(),
                          focusedBorder: _fieldBorder(kPrimaryColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: Colors.transparent,
                      child: Ink(
                        width: 50,
                        height: 50,
                        decoration: const BoxDecoration(
                          gradient: kPrimaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _sendMessage,
                          child: const Icon(
                            Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _fieldBorder([Color color = kBorderColor]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(
        color: color,
        width: color == kPrimaryColor ? 1.6 : 1,
      ),
    );
  }

  Widget _chip(String label) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(side: BorderSide(color: kBorderColor)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _fillSuggestion(label),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Text(
              label,
              style: kLabelStyle.copyWith(
                fontSize: 13,
                color: kTextPrimaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiAvatar extends StatelessWidget {
  const _AiAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: const BoxDecoration(
        gradient: kPrimaryGradient,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.auto_awesome_rounded,
        size: 16,
        color: Colors.white,
      ),
    );
  }
}

/// Three dots that pulse one after another while the AI "types".
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = (_controller.value - i * 0.18) % 1.0;
            final strength = math.sin(t * math.pi);
            return Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.25 + 0.75 * strength),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

/// A single chat message.
class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isUrdu;
  final DateTime time;

  _ChatMessage({
    required this.text,
    required this.isUser,
    required this.isUrdu,
    required this.time,
  });
}
