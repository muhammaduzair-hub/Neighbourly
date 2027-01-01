import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../events/data/event_repository.dart';
import '../../events/presentation/event_page.dart';
import '../../explore/data/help_repository.dart';
import '../../explore/nearby_store.dart';
import '../../explore/presentation/help_page.dart';
import '../../feed/data/feed_repository.dart';
import '../../feed/feed_store.dart';
import '../../feed/presentation/post_page.dart';
import '../../orders/order_store.dart';
import '../../orders/presentation/order_page.dart';
import '../activity_store.dart';
import '../chat_store.dart';
import '../data/activity_repository.dart';
import '../data/chat_repository.dart';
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
  bool _opening = false;

  String _label(String name, int unread) =>
      unread == 0 ? name : context.l10n.withCount(name, unread);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([chatStore, activityStore]),
      builder: (context, _) => TabScaffold(
        title: context.l10n.messages,
        onRefresh: refreshFeed,
        children: [
          NSegControl(
            options: [
              _label(context.l10n.chats, chatStore.unread),
              _label(context.l10n.activity, activityStore.unread),
            ],
            selected: _segment,
            onChanged: (i) => setState(() => _segment = i),
          ),
          if (_segment == 0) ..._chats(),
          if (_segment == 1) ..._activity(),
        ],
      ),
    );
  }

  List<Widget> _chats() {
    final l10n = context.l10n;
    if (chatStore.items.isNotEmpty) {
      return [for (final c in chatStore.items) _ChatRow(chat: c)];
    }
    return [
      if (chatStore.failed)
        _notLoaded()
      else if (!chatStore.loaded)
        const NLoading()
      else
        NEmptyState(
          message: l10n.noConversations,
          note: l10n.noConversationsNote,
          action: NButton(
            label: l10n.findNeighbours,
            onPressed: () {
              exploreSegment.value = 3;
              homeTab.value = 1;
            },
          ),
        ),
    ];
  }

  List<Widget> _activity() {
    final l10n = context.l10n;
    final unread = activityStore.unread;
    if (activityStore.items.isEmpty) {
      return [
        if (activityStore.failed)
          _notLoaded()
        else if (!activityStore.loaded)
          const NLoading()
        else
          NEmptyState(message: l10n.noActivity, note: l10n.noActivityNote),
      ];
    }
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NMeta(l10n.unreadCount(unread)),
          NLink(
            l10n.markAllRead,
            muted: true,
            onTap: unread == 0 ? null : _markAllRead,
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final a in activityStore.items)
        _ActivityRow(activity: a, onTap: () => _open(a)),
    ];
  }

  Widget _notLoaded() => NEmptyState(
    message: context.l10n.listNotLoaded,
    action: NButton(
      label: context.l10n.tryAgain,
      onPressed: () => unawaited(refreshFeed()),
    ),
  );

  Future<void> _markAllRead() async {
    final l10n = context.l10n;
    var said = l10n.allCaughtUp;
    try {
      await activityStore.markRead();
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (mounted) toast(context, said);
  }

  /// Opens the post, request, event or order it is about.
  Future<void> _open(Activity a) async {
    if (_opening) return;
    _opening = true;
    final l10n = context.l10n;
    // Stays unread when this fails, which says enough.
    unawaited(
      activityStore.markRead(a).catchError((_) {}, test: (e) => e is Failure),
    );
    try {
      final page = await _pageFor(a);
      if (!mounted) return;
      if (page == null) {
        toast(context, l10n.noLongerThere);
      } else {
        openPage<void>(context, page);
      }
    } on Failure catch (f) {
      if (mounted) toast(context, l10n.failure(f));
    } finally {
      _opening = false;
    }
  }

  /// Null when it is gone.
  Future<Widget?> _pageFor(Activity a) async {
    final id = a.itemId;
    switch (a.type) {
      case 'post':
        final post =
            feedStore.posts.where((p) => p.id == id).firstOrNull ??
            await feed.one(id);
        return post == null ? null : PostPage(post: post);
      case 'help':
        final help = nearbyStore.helpById(id) ?? await helpData.one(id);
        return help == null ? null : HelpPage(help: help);
      case 'order':
        if (orderStore.byId(id) == null && !await orderStore.load()) {
          throw Failure.offline;
        }
        return orderStore.byId(id) == null ? null : OrderPage(id: id);
      default:
        final event = nearbyStore.eventById(id) ?? await eventData.one(id);
        return event == null ? null : EventPage(event: event);
    }
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat});

  final Chat chat;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Press(
        onTap: () => openPage<void>(
          context,
          ChatPage(
            personId: chat.personId,
            name: chat.name,
            avatar: chat.avatar,
          ),
        ),
        child: Glass(
          edge: AppColors.cardEdge,
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              NAvatar(initials: initialsOf(chat.name), photo: chat.avatar),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NBeside(
                      align: CrossAxisAlignment.center,
                      end: NMeta(context.l10n.chatTime(chat.lastAt)),
                      child: NName(chat.name),
                    ),
                    Text(
                      // One line, whatever was typed.
                      (chat.lastMine
                              ? context.l10n.youSaid(chat.last)
                              : chat.last)
                          .replaceAll('\n', ' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: figtree(14, color: c.muted),
                    ),
                  ],
                ),
              ),
              if (chat.unread > 0)
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 22,
                    minHeight: 22,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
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

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.onTap});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unread = !activity.read;
    return NCard(
      padding: const EdgeInsets.all(14),
      gap: 10,
      border: unread ? c.primary : null,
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
              switch (activity.kind) {
                _ when activity.type == 'order' => NIcons.receipt,
                'comment' => NIcons.chat,
                'offer' || 'chosen' => NIcons.hands,
                'thanked' => NIcons.heart,
                _ => NIcons.cal,
              },
              size: 20.8,
              filled: activity.kind == 'thanked',
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  context.l10n.activityText(activity),
                  style: figtree(
                    15,
                    w: unread ? 600 : 400,
                    lh: 1.4,
                    color: c.text,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 19),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: NMeta(context.l10n.ago(activity.at)),
                  ),
                ),
              ],
            ),
          ),
          if (unread)
            Semantics(
              label: context.l10n.unread,
              child: Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: c.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
