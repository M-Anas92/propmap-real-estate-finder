import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/chat_model.dart';
import '../../services/chat_service.dart';
import '../../services/property_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/animations.dart';
import '../../widgets/tab_header.dart';
import '../seller/widgets/seller_ui.dart';
import 'chat_screen.dart';

/// The Messages tab. Buyers see their chats with sellers; the Seller panel
/// ([asSeller]) sees chats with buyers about the seller's listings.
class MessagesScreen extends StatelessWidget {
  final bool asSeller;

  const MessagesScreen({super.key, this.asSeller = false});

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatService>();
    final threads = chat.threadsAs(seller: asSeller);
    final unread = chat.unreadCount(seller: asSeller);
    final subtitle = asSeller
        ? 'Chats with buyers about your listings.'
        : 'Chats with sellers about their listings.';

    final list = _ThreadList(
      threads: threads,
      status: chat.status,
      uid: chat.uid ?? '',
      asSeller: asSeller,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            if (unread > 0) PillChip(label: '$unread new'),
          ],
        ),
      ),
    );

    // Each panel keeps its own header style.
    if (asSeller) {
      return Scaffold(
        appBar: sellerAppBar(context, 'Messages', showBack: false),
        body: Padding(padding: const EdgeInsets.only(top: 20), child: list),
      );
    }
    return Column(
      children: [
        TabHeader(
          title: 'Messages',
          action: Icon(Icons.forum_outlined, color: context.colors.primary),
        ),
        const SizedBox(height: 16),
        Expanded(child: list),
      ],
    );
  }
}

class _ThreadList extends StatelessWidget {
  final List<ChatThread> threads;
  final LoadStatus status;
  final String uid;
  final bool asSeller;
  final Widget header;

  const _ThreadList({
    required this.threads,
    required this.status,
    required this.uid,
    required this.asSeller,
    required this.header,
  });

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (threads.isEmpty && status == LoadStatus.loading) {
      body = const Padding(
        padding: EdgeInsets.only(top: 60),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (threads.isEmpty && status == LoadStatus.error) {
      body = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const InfoBox(
              title: 'Could not load messages',
              message: 'Check your internet connection and try again.',
              tone: InfoTone.danger,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: context.read<ChatService>().retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
    } else if (threads.isEmpty) {
      body = _Empty(asSeller: asSeller);
    } else {
      body = Column(
        children: [
          for (var i = 0; i < threads.length; i++)
            FadeSlideIn(
              index: i,
              child: _ThreadTile(thread: threads[i], uid: uid),
            ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSizes.navBarClearance),
      children: [header, body],
    );
  }
}

class _ThreadTile extends StatelessWidget {
  final ChatThread thread;
  final String uid;

  const _ThreadTile({required this.thread, required this.uid});

  static String _stamp(DateTime d) {
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return DateFormatter.time(d);
    }
    return DateFormatter.date(d).replaceFirst(' ${now.year}', '');
  }

  @override
  Widget build(BuildContext context) {
    final unread = thread.isUnreadFor(uid);
    final preview = thread.lastMessage.isEmpty
        ? 'No messages yet'
        : '${thread.lastSenderId == uid ? 'You: ' : ''}${thread.lastMessage}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          onTap: () => openChat(context, () async => thread),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              border: Border.all(
                color: unread ? context.colors.primary : context.colors.border,
              ),
            ),
            child: Row(
              children: [
                ChatInitials(name: thread.otherName(uid)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              thread.otherName(uid),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            _stamp(thread.updatedAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: unread
                                  ? context.colors.primary
                                  : context.colors.textSecondary,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        thread.propertyTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: unread
                                    ? context.colors.textPrimary
                                    : context.colors.textSecondary,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: context.colors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final bool asSeller;

  const _Empty({required this.asSeller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: context.colors.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.forum_outlined,
              size: 40,
              color: context.colors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No messages yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            asSeller
                ? 'When a buyer messages you about a listing, the chat shows '
                      'up here. You can also tap "Message buyer" on an inquiry '
                      'or a purchase request.'
                : 'Open a property listed by a seller and tap the chat button '
                      'to ask about the price or a visit.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
