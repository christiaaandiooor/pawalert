// PawAlert - Pantalla 9: Mis chats
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'p10_chat.dart';

class PantallaChats extends StatelessWidget {
  const PantallaChats({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final chats = store.conversations;
        return Scaffold(
          appBar: const PawAppBar(title: 'Mensajes'),
          body: SafeArea(
            child: chats.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'Aún no tienes chats.\nAbre un reporte y toca '
                        '"Contactar al dueño" para escribirle. 💬',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: chats.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final c = chats[i];
                      final other = c.otherName(store.myId);
                      final unread = store.notifications
                          .where((n) => !n.read && n.conversationId == c.id)
                          .length;
                      return Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: AppColors.surfaceBorder),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: InitialAvatar(other),
                          title: Text(
                            '$other · ${c.petName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          subtitle: Text(
                            c.lastText.isEmpty ? 'Sin mensajes' : c.lastText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                timeAgo(c.updated),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(height: 4),
                                Badge(
                                  label: Text('$unread'),
                                  backgroundColor: AppColors.lostFg,
                                ),
                              ],
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PantallaChat(conversationId: c.id),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
