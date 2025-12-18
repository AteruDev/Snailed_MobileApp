import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../secrets.dart';

class AIHelperPage extends StatefulWidget {
  final String? defaultQuestion;
  const AIHelperPage({super.key, this.defaultQuestion});

  @override
  State<AIHelperPage> createState() => _AIHelperPageState();
}

class _AIHelperPageState extends State<AIHelperPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late GenerativeModel _model;
  final ScrollController _scrollController = ScrollController();

  bool _loading = false;
  List<Map<String, String>> _messages = [];

  late AnimationController _dotsController;

  bool _showScrollToBottom = false;
  DateTime? _lastShownTime;

  @override
  void initState() {
    super.initState();
    _model = GenerativeModel(
      model: "models/gemini-2.0-flash",
      apiKey: GEMINI_API_KEY,
    );

    _dotsController =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat();

    _scrollController.addListener(() {
      final distanceFromBottom =
          _scrollController.position.maxScrollExtent - _scrollController.offset;

      final shouldShow = distanceFromBottom > 200;

      if (_showScrollToBottom != shouldShow) {
        setState(() {
          _showScrollToBottom = shouldShow;
          _lastShownTime = DateTime.now();
        });

        if (shouldShow) {
          Future.delayed(const Duration(seconds: 5), () {
            if (_showScrollToBottom &&
                _lastShownTime != null &&
                DateTime.now().difference(_lastShownTime!) >
                    const Duration(seconds: 5)) {
              if (mounted) {
                setState(() => _showScrollToBottom = false);
              }
            }
          });
        }
      }
    });

    _loadMessages();

    if (widget.defaultQuestion != null && widget.defaultQuestion!.isNotEmpty) {
      _controller.text = widget.defaultQuestion!;
      Future.delayed(const Duration(milliseconds: 400), _askAI);
    }
  }

  @override
  void dispose() {
    _dotsController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString("ai_messages");
    if (stored != null) {
      final decoded = jsonDecode(stored) as List;
      setState(() {
        _messages =
            decoded.map((e) => Map<String, String>.from(e as Map)).toList();
      });
    }
  }

  Future<void> _saveMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("ai_messages", jsonEncode(_messages));
  }

  Future<void> _askAI() async {
    final question = _controller.text.trim();
    if (question.isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "text": question});
      _controller.clear();
      _loading = true;
    });
    await _saveMessages();
    _scrollToBottom();

    setState(() {
      _messages.add({"role": "ai", "text": ""});
    });

    try {
      final systemInstruction = Content.text(
        "You are an expert rice farming assistant. "
        "You ONLY answer questions related to farming, rice cultivation, "
        "irrigation, water management, pest control, soil, and crop growth. "
        "If a user asks something unrelated, politely refuse and redirect them.",
      );

      final history = _messages.takeLast(10).map((msg) {
        return Content.text("${msg['role']}: ${msg['text']}");
      }).toList();

      final fullContext = [systemInstruction, ...history];

      final stream = _model.generateContentStream(fullContext);

      String buffer = "";
      await for (final event in stream) {
        if (event.text != null) {
          buffer += event.text!;
          setState(() {
            _messages[_messages.length - 1]["text"] = buffer;
          });
          _scrollToBottom();
        }
      }

      await _saveMessages();
    } catch (e) {
      setState(() {
        _messages[_messages.length - 1]["text"] = "Error: $e";
      });
      await _saveMessages();
    } finally {
      setState(() {
        _loading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildMessage(Map<String, String> msg) {
    final isUser = msg["role"] == "user";
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: isUser ? Colors.green[400] : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          msg["text"]!,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _typingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedBuilder(
          animation: _dotsController,
          builder: (context, child) {
            int dotCount = ((_dotsController.value * 3).floor() % 3) + 1;
            return Text(
              "AI is typing${"." * dotCount}",
              style: const TextStyle(color: Colors.black54, fontSize: 14),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Helper"),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () async {
              setState(() => _messages.clear());
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove("ai_messages");
            },
          )
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  reverse: false,
                  itemCount: _messages.length + (_loading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_loading && index == _messages.length) {
                      return _typingIndicator();
                    }
                    return _buildMessage(_messages[index]);
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: const InputDecoration(
                            hintText:
                                "Ask about rice farming, water, or pests...",
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _askAI(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send, color: Colors.green),
                        onPressed: _askAI,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          Positioned(
            right: 16,
            bottom: 80,
            child: AnimatedOpacity(
              opacity: _showScrollToBottom ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showScrollToBottom,
                child: FloatingActionButton(
                  backgroundColor: Colors.green,
                  mini: true,
                  onPressed: _scrollToBottom,
                  child: const Icon(Icons.arrow_downward),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension<T> on List<T> {
  List<T> takeLast(int count) =>
      length <= count ? this : sublist(length - count);
}
