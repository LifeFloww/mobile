import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/api_config.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ChatbotLauncher extends StatelessWidget {
  const ChatbotLauncher({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'chatbot-launcher',
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 6,
      onPressed: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _ChatbotSheet(),
        );
      },
      child: const Icon(Icons.smart_toy_outlined),
    );
  }
}

class _ChatbotSheet extends StatefulWidget {
  const _ChatbotSheet();

  @override
  State<_ChatbotSheet> createState() => _ChatbotSheetState();
}

class _ChatbotSheetState extends State<_ChatbotSheet> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _sessionId = 'mobile-${DateTime.now().millisecondsSinceEpoch}';

  final List<_ChatEntry> _messages = [
    const _ChatEntry(
      text: 'Bonjour, je suis l assistant BKS. Comment puis-je vous aider ?',
      isUser: false,
    ),
  ];

  List<String> _suggestions = [];
  bool _loadingSuggestions = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions() async {
    final result = await ApiService.get(ApiConfig.chatbotSuggestions);
    if (!mounted) return;

    final suggestions = <String>[];
    if (result['success'] && result['data'] is Map) {
      final data = Map<String, dynamic>.from(result['data']);
      suggestions.addAll(_extractSuggestions(data['suggestions']));
      suggestions.addAll(_extractSuggestions(data['quickActions']));
    }

    setState(() {
      _suggestions = suggestions.take(6).toList();
      _loadingSuggestions = false;
    });
  }

  List<String> _extractSuggestions(dynamic raw) {
    if (raw is! List) return const [];

    return raw
        .map((item) {
          if (item is String) return item.trim();
          if (item is Map) {
            return (item['label'] ?? item['action'] ?? item['nom'] ?? '')
                .toString()
                .trim();
          }
          return item.toString().trim();
        })
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Future<void> _sendMessage([String? preset]) async {
    final message = (preset ?? _messageCtrl.text).trim();
    if (message.isEmpty || _sending) return;

    setState(() {
      _messages.add(_ChatEntry(text: message, isUser: true));
      _sending = true;
    });
    _messageCtrl.clear();
    _scrollToBottom();

    final result = await ApiService.post(ApiConfig.chatbotMessage, {
      'message': message,
      'sessionId': _sessionId,
    });

    if (!mounted) return;

    if (result['success'] && result['data'] is Map) {
      final data = Map<String, dynamic>.from(result['data']);
      final reponse = (data['reponse'] ?? '').toString().trim();

      setState(() {
        _messages.add(
          _ChatEntry(
            text: reponse.isEmpty
                ? 'Je n ai pas pu generer une reponse pour le moment.'
                : reponse,
            isUser: false,
          ),
        );
        _suggestions = _extractSuggestions(data['suggestions']).take(6).toList();
        _sending = false;
      });
    } else {
      setState(() {
        _messages.add(
          _ChatEntry(
            text: result['message']?.toString() ??
                'Le chatbot ne repond pas pour le moment.',
            isUser: false,
          ),
        );
        _sending = false;
      });
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.82,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.smart_toy_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Assistant BKS', style: AppTextStyles.h3),
                          Text(
                            'Posez une question sur vos dons, badges ou profil.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_sending && index == _messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }

                    final entry = _messages[index];
                    return Align(
                      alignment: entry.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: entry.isUser
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          entry.text,
                          style: GoogleFonts.inter(
                            color: entry.isUser
                                ? Colors.white
                                : AppColors.text,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_loadingSuggestions || _suggestions.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _loadingSuggestions
                        ? [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ]
                        : _suggestions
                            .map(
                              (suggestion) => ActionChip(
                                label: Text(suggestion),
                                onPressed: _sending
                                    ? null
                                    : () => _sendMessage(suggestion),
                                backgroundColor: AppColors.errorLight,
                                labelStyle: GoogleFonts.inter(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageCtrl,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Ecrire un message...',
                          prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: IconButton(
                        onPressed: _sending ? null : () => _sendMessage(),
                        icon: const Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatEntry {
  final String text;
  final bool isUser;

  const _ChatEntry({
    required this.text,
    required this.isUser,
  });
}
