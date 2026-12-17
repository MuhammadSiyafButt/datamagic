import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/data/dataset_stats.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';

/// File-based Chatbot (RAG-style).
///
/// Jab user kisi dataset ka dashboard kholta hai, toh chat screen usi
/// dataset ke data par sawal jawab karti hai. Dummy/canned answers ki
/// jagah ab real data se calculate kiye gaye jawab milte hain.
class ChatScreen extends StatefulWidget {
  final String? datasetId;
  final String datasetName;

  const ChatScreen({super.key, this.datasetId, this.datasetName = 'Dataset'});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;

  // Dataset data loaded from Firestore
  List<Map<String, dynamic>> _rows = [];
  List<String> _headers = [];
  DatasetStats? _stats;
  bool _isLoading = true;
  String? _loadError;

  final DatasetRepository _repo = DatasetRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _datasetsCollection =>
      _firestore.collection('datasets');

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadDataset();
    _addBotMessage(
      'Assalam-o-Alaikum! Main aapke data ka chatbot hoon. '
      'Aap is file ke baare mein kuch bhi pooch sakte hain '
      '(total rows, columns, max, min, average, waghera).',
    );
  }

  Future<void> _loadDataset() async {
    if (widget.datasetId == null || _uid == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Dataset not available. Please log in and try again.';
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Load dataset metadata with timeout
      final dataset = await _repo.getDataset(widget.datasetId!).timeout(
        const Duration(seconds: 15),
      );
      if (dataset == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _loadError = 'Dataset not found.';
        });
        return;
      }

      _headers = dataset.headers;

      // Load rows using direct get() instead of stream for reliability
      final rowsRef =
          _datasetsCollection.doc(widget.datasetId!).collection('rows');
      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await rowsRef.orderBy('position').get().timeout(
              const Duration(seconds: 15),
            );
      } catch (_) {
        // Fallback if orderBy/index fails
        snapshot = await rowsRef.get().timeout(
              const Duration(seconds: 15),
            );
      }
      _rows = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          ...Map<String, dynamic>.from(data['values'] ?? {}),
          '_position': (data['position'] as num?)?.toInt() ?? 0,
        };
      }).toList()
        ..sort((a, b) =>
            ((a['_position'] as int?) ?? 0).compareTo((b['_position'] as int?) ?? 0));

      // Compute stats
      _stats = DatasetStatsService.compute(_headers, _rows);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Data load timed out. Please check your internet connection and try again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load data: $e';
      });
    }
  }

  bool _isUrduText(String text) {
    return text.codeUnits.any((codeUnit) => codeUnit >= 0x0600 && codeUnit <= 0x06FF);
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: false,
          isUrdu: _isUrduText(text),
          time: DateTime.now(),
        ),
      );
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: true,
          isUrdu: _isUrduText(text),
          time: DateTime.now(),
        ),
      );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// Simple RAG-style answer engine based on uploaded data.
  String _generateAnswer(String question) {
    final q = question.trim().toLowerCase();

    if (_stats == null || _rows.isEmpty) {
      return _isUrduText(question)
          ? 'Abhi data available nahi hai. Thora ruko aur dobara koshish karein.'
          : 'No data available yet. Please wait and try again.';
    }

    final urdu = _isUrduText(question);

    // Helper: find column by name in question
    String? _findColumn() {
      for (final h in _headers) {
        if (q.contains(h.toLowerCase())) return h;
      }
      return null;
    }

    // Greetings
    if (q.contains('hello') || q.contains('hi') || q.contains('salam') ||
        q.contains('assalam') || q.contains('namaste')) {
      return urdu
          ? 'Assalam-o-Alaikum! Main aapke data ka chatbot hoon. Kuch poochein.'
          : 'Hello! I am your data chatbot. Ask me anything.';
    }

    // Total rows / count
    if (q.contains('total') || q.contains('count') || q.contains('rows') ||
        q.contains('records') || q.contains('kitne') || q.contains('row')) {
      if (urdu) {
        return 'Is dataset mein total ${_stats!.totalRecords} records hain.';
      }
      return 'This dataset has ${_stats!.totalRecords} total records.';
    }

    // Total columns
    if (q.contains('column') || q.contains('header') || q.contains('columns')) {
      if (urdu) {
        return 'Is dataset mein ${_stats!.totalColumns} columns hain: ${_headers.join(', ')}.';
      }
      return 'This dataset has ${_stats!.totalColumns} columns: ${_headers.join(', ')}.';
    }

    // Column-specific questions: max / min / average / sum
    final column = _findColumn();
    if (column != null) {
      final colStat = _stats!.columns.firstWhere(
        (c) => c.name.toLowerCase() == column.toLowerCase(),
        orElse: () => _stats!.columns.first,
      );

      if (q.contains('max') || q.contains('highest') ||
          q.contains('sab se zyada') || q.contains('barah')) {
        if (!colStat.isNumeric) {
          return urdu
              ? 'Column "$column" numeric nahi hai, is liye max nahi nikal sakte.'
              : 'Column "$column" is not numeric, cannot calculate max.';
        }
        if (urdu) {
          return 'Column "$column" ki sab se zyada value ${colStat.max!.toStringAsFixed(2)} hai.';
        }
        return 'The maximum value of "$column" is ${colStat.max!.toStringAsFixed(2)}.';
      }

      if (q.contains('min') || q.contains('lowest') ||
          q.contains('sab se kam') || q.contains('kam se kam')) {
        if (!colStat.isNumeric) {
          return urdu
              ? 'Column "$column" numeric nahi hai, is liye min nahi nikal sakte.'
              : 'Column "$column" is not numeric, cannot calculate min.';
        }
        if (urdu) {
          return 'Column "$column" ki sab se kam value ${colStat.min!.toStringAsFixed(2)} hai.';
        }
        return 'The minimum value of "$column" is ${colStat.min!.toStringAsFixed(2)}.';
      }

      if (q.contains('average') || q.contains('mean') ||
          q.contains('ausat') || q.contains('avg')) {
        if (!colStat.isNumeric) {
          return urdu
              ? 'Column "$column" numeric nahi hai, is liye average nahi nikal sakte.'
              : 'Column "$column" is not numeric, cannot calculate average.';
        }
        if (urdu) {
          return 'Column "$column" ki average value ${colStat.average!.toStringAsFixed(2)} hai.';
        }
        return 'The average value of "$column" is ${colStat.average!.toStringAsFixed(2)}.';
      }

      if (q.contains('sum') || q.contains('total') || q.contains('jama') ||
          q.contains('kul')) {
        if (!colStat.isNumeric) {
          return urdu
              ? 'Column "$column" numeric nahi hai, is liye sum nahi nikal sakte.'
              : 'Column "$column" is not numeric, cannot calculate sum.';
        }
        if (urdu) {
          return 'Column "$column" ki kul sum ${colStat.sum!.toStringAsFixed(2)} hai.';
        }
        return 'The sum of "$column" is ${colStat.sum!.toStringAsFixed(2)}.';
      }
    }

    // General average of all numeric columns
    if (q.contains('average') || q.contains('mean') || q.contains('ausat')) {
      final numeric = _stats!.numericColumns;
      if (numeric.isEmpty) {
        return urdu ? 'Koi numeric column nahi mila.' : 'No numeric column found.';
      }
      final avg = numeric.fold<double>(0, (s, c) => s + (c.average ?? 0)) / numeric.length;
      return urdu
          ? 'Sabhi numeric columns ki average ${avg.toStringAsFixed(2)} hai.'
          : 'Average of all numeric columns is ${avg.toStringAsFixed(2)}.';
    }

    // Category counts for a categorical column
    if (q.contains('category') || q.contains('categories') ||
        q.contains('count per') || q.contains('har category')) {
      final categorical = _stats!.categoricalColumns;
      if (categorical.isEmpty) {
        return urdu ? 'Koi categorical column nahi mila.' : 'No categorical column found.';
      }
      final c = categorical.first;
      final top = c.categoryCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topEntry = top.first;
      return urdu
          ? 'Column "${c.name}" mein sab se zyada "${topEntry.key}" hai (${topEntry.value} records).'
          : 'In "${c.name}", "${topEntry.key}" is highest with ${topEntry.value} records.';
    }

    // Default fallback
    if (urdu) {
      return 'Main is sawal ka jawab nahi de sakta. Please try: total rows, columns, max, min, average, ya sum poochein kisi column ke baare mein.';
    }
    return 'I cannot answer this question. Try asking: total rows, columns, max, min, average, or sum of a specific column.';
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isTyping) return;

    _addUserMessage(text);
    _messageController.clear();
    setState(() => _isTyping = true);
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final answer = _generateAnswer(text);
      setState(() {
        _messages.add(
          _ChatMessage(
            text: answer,
            isUser: false,
            isUrdu: _isUrduText(answer),
            time: DateTime.now(),
          ),
        );
        _isTyping = false;
      });
      _scrollToBottom();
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
          maxWidth: MediaQuery.of(context).size.width * 0.75,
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
        mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: kPrimaryColor,
              child: const Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Column(
            crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [bubble, time],
          ),
          if (msg.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: kTextSecondaryColor,
              child: const Icon(Icons.person_rounded, size: 16, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 14,
            backgroundColor: kPrimaryColor,
            child: Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
          ),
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
            const CircleAvatar(
              radius: 30,
              backgroundColor: kPrimaryColor,
              child: Icon(Icons.auto_awesome_rounded, size: 34, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              'Ask about your data',
              style: kHeadingStyle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask questions about "${widget.datasetName}" in English or Urdu.',
              style: kCaptionStyle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'AI Chat'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'AI Chat'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: kErrorColor, size: 48),
                const SizedBox(height: 12),
                Text(
                  _loadError!,
                  style: kCaptionStyle,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: 'AI Chat — ${widget.datasetName}',
        showBack: true,
      ),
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
                          hintText: 'Ask a question about your data...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kBorderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kBorderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: const BorderSide(color: kPrimaryColor, width: 1.6),
                          ),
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
                          onTap: _isTyping ? null : _sendMessage,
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
}

/// Three dots that pulse while bot "types".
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
