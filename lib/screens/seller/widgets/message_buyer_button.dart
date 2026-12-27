import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/property_model.dart';
import '../../../services/chat_service.dart';
import '../../chat/chat_screen.dart';

/// "Message Ayesha": opens (or starts) the chat with the buyer who sent an
/// inquiry or a Buy/Rent request. Hidden when the listing was deleted or the
/// buyer's account is unknown (records saved before chat existed).
class MessageBuyerButton extends StatelessWidget {
  final Property? property;
  final String buyerId;
  final String buyerName;

  const MessageBuyerButton({
    super.key,
    required this.property,
    required this.buyerId,
    required this.buyerName,
  });

  @override
  Widget build(BuildContext context) {
    final listing = property;
    if (listing == null || buyerId.isEmpty) return const SizedBox.shrink();
    final first = buyerName.trim().split(' ').first;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: OutlinedButton.icon(
        onPressed: () => openChat(
          context,
          () => context.read<ChatService>().openWithBuyer(
            listing,
            buyerId: buyerId,
            buyerName: buyerName,
          ),
        ),
        icon: const Icon(Icons.forum_outlined, size: 18),
        label: Text(first.isEmpty ? 'Message buyer' : 'Message $first'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
      ),
    );
  }
}
