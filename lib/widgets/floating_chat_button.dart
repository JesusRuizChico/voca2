import 'package:flutter/material.dart';
import 'package:vocacional2/pages/shared/chatbot_page.dart';

class FloatingChatButton extends StatelessWidget {
  final bool isAdmin;

  const FloatingChatButton({super.key, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'chatbot_fab_${isAdmin ? "admin" : "user"}',
      onPressed: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 40,
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: ChatbotPage(isAdmin: isAdmin),
            ),
          ),
        );
      },
      backgroundColor: const Color(0xFF27096E),
      elevation: 6,
      child: const Icon(
        Icons.chat_bubble_outline,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}
