import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/widgets/app_widgets.dart';

/// Inbox (prototype `messages`): Chats and Activity segments.
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  int _seg = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: NTitle('Messages')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          NSegControl(
            options: const ['Chats', 'Activity'],
            selected: _seg,
            onChanged: (i) => setState(() => _seg = i),
          ),
          if (_seg == 0) ..._chats(context) else ..._activity(context),
        ],
      ),
    );
  }

  List<Widget> _chats(BuildContext context) {
    final t = Theme.of(context);
    return [
      for (final c in mockChats)
        InkWell(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ChatPage(name: c.name))),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.dividerColor)),
            ),
            child: Row(
              children: [
                NAvatar(initials: c.initials, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(c.name, style: t.textTheme.labelLarge),
                          ),
                          Text(c.time, style: t.textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        c.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.bodySmall?.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                if (c.unread > 0) ...[
                  const SizedBox(width: 8),
                  NBadge(label: '${c.unread}', solid: true),
                ],
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _activity(BuildContext context) {
    final t = Theme.of(context);
    return [
      for (final n in mockNotifs)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.colorScheme.surface,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(
              color: n.unread ? t.colorScheme.primary : t.dividerColor,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.colorScheme.primaryContainer,
                ),
                child: Icon(
                  Icons.notifications_none,
                  size: 18,
                  color: t.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.text,
                      style: t.textTheme.bodyMedium?.copyWith(
                        fontWeight: n.unread
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(n.time.toUpperCase(), style: t.textTheme.labelSmall),
                  ],
                ),
              ),
              if (n.unread)
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.colorScheme.secondary,
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

/// Chat thread (prototype `chat`): bubbles and a pinned composer.
class ChatPage extends StatelessWidget {
  const ChatPage({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final m in mockThreads[name] ?? const <MockMessage>[])
                  _Bubble(message: m),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: t.colorScheme.surface,
              border: Border(top: BorderSide(color: t.dividerColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: TextField(
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(
                          hintText: 'Write a message',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(999),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(999),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {},
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                      ),
                      child: const Text(
                        'Send',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final MockMessage message;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final mine = message.fromMe;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
          decoration: BoxDecoration(
            color: mine ? t.colorScheme.primary : t.colorScheme.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 6),
              bottomRight: Radius.circular(mine ? 6 : 18),
            ),
            border: mine ? null : Border.all(color: t.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.text,
                style: t.textTheme.bodyMedium?.copyWith(
                  color: mine
                      ? t.colorScheme.onPrimary
                      : t.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message.time,
                style: t.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: mine
                      ? t.colorScheme.onPrimary.withValues(alpha: 0.7)
                      : t.textTheme.bodySmall?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
