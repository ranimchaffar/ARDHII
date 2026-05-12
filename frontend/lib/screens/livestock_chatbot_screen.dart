import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/livestock_models.dart';
import '../providers/livestock_provider.dart';
import '../theme/app_theme.dart';

class LivestockChatbotScreen extends StatefulWidget {
  const LivestockChatbotScreen({super.key});

  @override
  State<LivestockChatbotScreen> createState() =>
      _LivestockChatbotScreenState();
}

class _LivestockChatbotScreenState extends State<LivestockChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    final provider = context.read<LivestockProvider>();
    await provider.sendChatMessage(text);

    // Scroll to bottom
    await Future.delayed(const Duration(milliseconds: 80));
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LivestockProvider>();
    final messages = provider.chatHistory;
    final loading = provider.chatLoading;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('VetBot Assistant'),
        leading: const BackButton(),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'New conversation',
              onPressed: provider.clearChat,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? _buildIntro()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: messages.length + (loading ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == messages.length) return _buildTyping();
                        return _MessageBubble(message: messages[i]);
                      },
                    ),
            ),
            if (provider.chatError.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: const Color(0xFFFEEFEE),
                child: Text(
                  provider.chatError,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: const Color(0xFF992C2C),
                  ),
                ),
              ),
            _buildComposer(loading),
          ],
        ),
      ),
    );
  }

  Widget _buildIntro() {
    final suggestions = [
      'My dog has been vomiting for 2 days, what should I do?',
      'How can I tell if my chicken has coccidiosis?',
      'What\'s a normal body temperature for a cat?',
      'Should I worry about my cow\'s reduced appetite?',
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF185FA5), Color(0xFF2A88D6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask VetBot',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'AI assistant for animal health questions. Decision support only — confirm with a vet.',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.85),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'TRY ASKING',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.gray400,
            ),
          ),
          const SizedBox(height: 10),
          ...suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    _controller.text = s;
                    _send();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ArdhiColors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ArdhiColors.gray200),
                    ),
                    child: Text(
                      s,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ArdhiColors.gray800,
                      ),
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ArdhiColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ArdhiColors.gray200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _Dot(delay: i * 200),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(bool loading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: ArdhiColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: ArdhiColors.gray200),
                ),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  maxLines: 4,
                  minLines: 1,
                  style: GoogleFonts.dmSans(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Ask anything…',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF185FA5),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.arrow_upward, color: Colors.white),
                onPressed: loading ? null : _send,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const _BotAvatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? const Color(0xFF185FA5)
                    : ArdhiColors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(14),
                  topRight: const Radius.circular(14),
                  bottomLeft: Radius.circular(isUser ? 14 : 2),
                  bottomRight: Radius.circular(isUser ? 2 : 14),
                ),
                border: isUser
                    ? null
                    : Border.all(color: ArdhiColors.gray200),
              ),
              child: Text(
                message.content,
                style: GoogleFonts.dmSans(
                  fontSize: 13.5,
                  height: 1.45,
                  color: isUser ? Colors.white : ArdhiColors.gray900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotAvatar extends StatelessWidget {
  const _BotAvatar();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(
        color: Color(0xFFE6F1FB),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Text('🐾', style: TextStyle(fontSize: 16)),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctl.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctl,
      builder: (_, __) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: ArdhiColors.gray400.withOpacity(0.4 + 0.6 * _ctl.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
