import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/chat_model.dart';
import '../../services/chat_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/property_image.dart';
import '../seller/widgets/seller_ui.dart';

/// Opens a conversation. [open] finds or creates it (see [ChatService]);
/// while it runs nothing else happens, and a failure shows a short message.
Future<void> openChat(
  BuildContext context,
  Future<ChatThread> Function() open,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  try {
    final thread = await open();
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: thread.id)),
    );
  } catch (e) {
    debugPrint('Could not open chat: $e');
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not open the chat. Check your internet.'),
      ),
    );
  }
}

/// One buyer <-> seller conversation about one listing. Messages arrive
/// live; opening the page marks the conversation as read.
class ChatScreen extends StatefulWidget {
  final String chatId;

  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  late final Stream<List<ChatMessage>> _messages = context
      .read<ChatService>()
      .messages(widget.chatId);
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(ChatThread thread) async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _text.clear();
    try {
      await context.read<ChatService>().send(thread, text);
    } catch (e) {
      debugPrint('Could not send message: $e');
      if (!mounted) return;
      _text.text = text; // give the text back so it is not lost
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message not sent. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatService>();
    final uid = chat.uid ?? '';
    final thread = chat.thread(widget.chatId);

    if (thread == null) {
      return Scaffold(
        appBar: sellerAppBar(context, 'Chat'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Opening (or new messages arriving while open) counts as reading.
    if (thread.isUnreadFor(uid)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) chat.markRead(thread);
      });
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            ChatInitials(name: thread.otherName(uid), size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    thread.otherName(uid),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    thread.otherRole(uid),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(65),
          child: _PropertyStrip(thread: thread),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _CenterNote(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load messages',
                    message: 'Check your internet and open the chat again.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _MessageList(
                  messages: snapshot.data!,
                  uid: uid,
                  otherName: thread.otherName(uid),
                );
              },
            ),
          ),
          _Composer(
            controller: _text,
            sending: _sending,
            onSend: () => _send(thread),
          ),
        ],
      ),
    );
  }
}

/// The listing this conversation is about, under the app bar.
class _PropertyStrip extends StatelessWidget {
  final ChatThread thread;

  const _PropertyStrip({required this.thread});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: PropertyImage(thread.propertyImage, width: 44, height: 44),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ABOUT THIS LISTING',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                    color: context.colors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  thread.propertyTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Messages, newest at the bottom, with a date label when the day changes.
class _MessageList extends StatelessWidget {
  final List<ChatMessage> messages;
  final String uid;
  final String otherName;

  const _MessageList({
    required this.messages,
    required this.uid,
    required this.otherName,
  });

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    const safety = Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: InfoBox(
        title: 'Chat safely',
        message:
            'PropMap does not handle payments. Never send money, card or '
            'bank details in chat – agree on the deal and visit in person.',
      ),
    );

    if (messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          safety,
          const SizedBox(height: 40),
          _CenterNote(
            icon: Icons.waving_hand_outlined,
            title: 'Say hello to $otherName',
            message:
                'Ask about the price, a visit or anything else about '
                'this listing.',
          ),
        ],
      );
    }

    // reverse: true keeps the list pinned to the newest message.
    final reversed = messages.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: reversed.length + 1,
      itemBuilder: (context, index) {
        if (index == reversed.length) return safety;
        final message = reversed[index];
        final older = index + 1 < reversed.length ? reversed[index + 1] : null;
        final newDay = older == null || !_sameDay(older.sentAt, message.sentAt);
        return Column(
          children: [
            if (newDay) _DayLabel(date: message.sentAt),
            _Bubble(message: message, mine: message.senderId == uid),
          ],
        );
      },
    );
  }
}

class _DayLabel extends StatelessWidget {
  final DateTime date;

  const _DayLabel({required this.date});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final label = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
        ? 'Yesterday'
        : DateFormatter.date(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: context.colors.tint,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;

  const _Bubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final fg = mine ? context.colors.onPrimary : context.colors.textPrimary;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: mine ? context.colors.primary : context.colors.surface,
            border: mine ? null : Border.all(color: context.colors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: Text(
                  message.text,
                  style: TextStyle(fontSize: 15, height: 1.35, color: fg),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormatter.time(message.sentAt),
                style: TextStyle(
                  fontSize: 10,
                  color: fg.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text field + send button, kept above the keyboard.
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final canSend = controller.text.trim().isNotEmpty && !sending;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                maxLength: ChatMessage.maxLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Write a message…',
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton.filled(
                tooltip: 'Send',
                onPressed: canSend ? onSend : null,
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round green initials used in the Messages list and the chat header.
class ChatInitials extends StatelessWidget {
  final String name;
  final double size;

  const ChatInitials({super.key, required this.name, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final letters = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.tint,
        shape: BoxShape.circle,
      ),
      child: Text(
        letters.isEmpty ? '?' : letters,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: context.colors.primary,
        ),
      ),
    );
  }
}

class _CenterNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _CenterNote({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: context.colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
