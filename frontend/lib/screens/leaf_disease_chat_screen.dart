import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/leaf_disease_models.dart';
import '../providers/leaf_disease_provider.dart';
import '../theme/app_theme.dart';

class LeafDiseaseChatScreen extends StatefulWidget {
  const LeafDiseaseChatScreen({super.key});

  @override
  State<LeafDiseaseChatScreen> createState() =>
      _LeafDiseaseChatScreenState();
}

class _LeafDiseaseChatScreenState
    extends State<LeafDiseaseChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final provider = context.read<LeafDiseaseProvider>();
    await provider.sendMessage(text);
    await Future.delayed(const Duration(milliseconds: 80));
    if (_scroll.hasClients) {
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LeafDiseaseProvider>();
    final messages = provider.chatHistory;
    final loading = provider.chatLoading;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('AgroBot'),
        leading: const BackButton(),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'New conversation',
              onPressed: provider.clearChat,
            )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? _buildIntro()
                  : ListView.builder(
                      controller: _scroll,
                      padding:
                          const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount:
                          messages.length + (loading ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == messages.length) {
                          return _buildTyping();
                        }
                        return _Bubble(message: messages[i]);
                      },
                    ),
            ),
            if (provider.chatError.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: const Color(0xFFFEEFEE),
                child: Text(provider.chatError,
                    style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: const Color(0xFF992C2C))),
              ),
            _buildComposer(loading),
          ],
        ),
      ),
    );
  }

  Widget _buildIntro() {
    final suggestions = [
      'My tomato leaves have brown spots — what is it?',
      'How to treat early blight on potatoes?',
      'Les feuilles de poivron ont des taches noires?',
      'ما هو علاج الفطريات على أوراق الطماطم؟',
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
                colors: [Color(0xFF0a4a2f), Color(0xFF1a7a4a)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ask AgroBot',
                    style: GoogleFonts.dmSerifDisplay(
                        fontSize: 22, color: Colors.white)),
                const SizedBox(height: 6),
                Text(
                  'Expert plant disease advice in EN / FR / AR. Powered by Groq.',
                  style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.85),
                      height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('TRY ASKING',
              style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: ArdhiColors.gray400)),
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
                    child: Text(s,
                        style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: ArdhiColors.gray800)),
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
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ArdhiColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ArdhiColors.gray200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                  3,
                  (i) => Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 2),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                              color: ArdhiColors.gray400
                                  .withOpacity(0.5),
                              shape: BoxShape.circle),
                        ),
                      )),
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
              offset: const Offset(0, -2))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 4),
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
                      hintText: 'Ask about plant diseases…',
                      border: InputBorder.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                  color: Color(0xFF1a7a4a), shape: BoxShape.circle),
              child: IconButton(
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Icon(Icons.arrow_upward,
                        color: Colors.white),
                onPressed: loading ? null : _send,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final LeafChatMessage message;
  const _Bubble({required this.message});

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
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                  color: Color(0xFFe8f5ee), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Text('🌿',
                  style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? const Color(0xFF1a7a4a)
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
                  color: isUser
                      ? Colors.white
                      : ArdhiColors.gray900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
