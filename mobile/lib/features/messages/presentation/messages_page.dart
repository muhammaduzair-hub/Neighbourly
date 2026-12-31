import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../events/presentation/event_page.dart';
import '../../orders/presentation/order_page.dart';
import 'chat_page.dart';

/// Chats and activity.
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key, this.activity = false});

  final bool activity;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  late int _segment = widget.activity ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => TabScaffold(
        title: context.l10n.messages,
        children: [
          NSegControl(
            options: [context.l10n.chats, context.l10n.activity],
            selected: _segment,
            onChanged: (i) => setState(() => _segment = i),
          ),
          if (_segment == 0)
            for (final c in store.chats)
              if (!store.isBlocked(c.name)) _ChatRow(chat: c),
          if (_segment == 1) ..._activity(),
        ],
      ),
    );
  }

  List<Widget> _activity() {
    final unread = store.notifs.where((n) => n.unread).length;
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NMeta(context.l10n.unreadCount(unread)),
          NLink(
            context.l10n.markAllRead,
            muted: true,
            onTap: unread == 0
                ? null
                : () {
                    store.update(() {
                      for (final n in store.notifs) {
                        n.unread = false;
                      }
                    });
                    toast(context, context.l10n.allCaughtUp);
                  },
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final n in store.notifs)
        _NotifRow(
          notif: n,
          onTap: () {
            store.update(() => n.unread = false);
            switch (n.target) {
              case NotifTarget.order:
                openPage<void>(context, const OrderPage());
              case NotifTarget.chat:
                openPage<void>(context, ChatPage(chat: store.chat('ravi')));
              case NotifTarget.event:
                openPage<void>(
                  context,
                  EventPage(event: store.events.firstWhere((e) => !e.mine)),
                );
              case NotifTarget.home:
                homeTab.value = 0;
            }
          },
        ),
    ];
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat});

  final MockChat chat;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Press(
        onTap: () => openPage<void>(context, ChatPage(chat: chat)),
        child: Glass(
          edge: AppColors.cardEdge,
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              NAvatar(initials: chat.initials),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 10,
                      children: [
                        Expanded(child: NName(chat.name)),
                        NMeta(chat.time),
                      ],
                    ),
                    Text(
                      chat.last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: figtree(14, color: c.muted),
                    ),
                  ],
                ),
              ),
              if (chat.unread > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      '${chat.unread}',
                      semanticsLabel: context.l10n.unreadCount(chat.unread),
                      style: figtree(12, w: 700, color: c.onPrimary),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifRow extends StatelessWidget {
  const _NotifRow({required this.notif, required this.onTap});

  final MockNotif notif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return NCard(
      padding: const EdgeInsets.all(14),
      gap: 10,
      border: notif.unread ? c.primary : null,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: NIcon(
              NIcons.values.byName(notif.icon),
              size: 20.8,
              filled: notif.icon == 'heart' || notif.icon == 'star',
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  notif.text,
                  style: figtree(
                    15,
                    w: notif.unread ? 600 : 400,
                    lh: 1.4,
                    color: c.text,
                  ),
                ),
                SizedBox(
                  height: 19,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: NMeta(notif.when),
                  ),
                ),
              ],
            ),
          ),
          if (notif.unread)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
