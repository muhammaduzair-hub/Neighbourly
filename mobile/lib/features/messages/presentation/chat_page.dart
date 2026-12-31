import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../orders/presentation/order_page.dart';

/// One conversation.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.chat});

  final MockChat chat;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _scroll = ScrollController();

  MockChat get _chat => widget.chat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chat.unread > 0) store.update(() => _chat.unread = 0);
      _toEnd();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  }

  void _send(String text) {
    store.update(() {
      _chat.messages.add(
        MockMessage(MessageKind.outgoing, text, context.l10n.now),
      );
      _chat.last = context.l10n.youSaid(text);
      _chat.time = context.l10n.now;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd());
  }

  Future<void> _options() async {
    final picked = await showNSheet<String>(
      context,
      title: context.l10n.conversation,
      builder: (context, _) => [
        for (final (icon, label) in [
          (NIcons.belloff, context.l10n.muteNotifications),
          (NIcons.flag, context.l10n.reportConversation),
          (NIcons.block, context.l10n.blockNeighbour),
        ])
          NOption(
            icon: icon,
            label: label,
            danger: icon == NIcons.block,
            last: icon == NIcons.block,
            onTap: () => Navigator.of(context).pop(icon.name),
          ),
      ],
    );
    if (!mounted) return;
    switch (picked) {
      case 'belloff':
        await showMuteSheet(context, _chat.name);
      case 'flag':
        toast(context, context.l10n.reportSent);
      case 'block':
        final blocked = await confirmBlock(context, _chat.name, _chat.initials);
        if (blocked && mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        controller: _scroll,
        heading: Row(
          spacing: 10,
          children: [
            NAvatar(initials: _chat.initials, size: 34),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [NName(_chat.name), NMeta(_chat.subtitle)],
              ),
            ),
          ],
        ),
        trailing: NIconButton(
          icon: NIcons.dots,
          tooltip: context.l10n.conversationOptions,
          onPressed: _options,
        ),
        bottomBar: ClipRect(
          child: BackdropFilter(
            filter: frost(18, 1),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                12,
                10,
                12,
                MediaQuery.viewInsetsOf(context).bottom > 0
                    ? 10
                    : bottomInset(context, 26),
              ),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: NInlineInput(
                hint: context.l10n.writeMessage,
                button: context.l10n.send,
                disableWhenEmpty: true,
                maxLength: 500,
                vertical: 12,
                onSend: _send,
              ),
            ),
          ),
        ),
        children: [
          if (_chat.hasOrder)
            const _OrderChip()
          else
            const SizedBox(height: 12),
          for (final (i, m) in _chat.messages.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: _Bubble(m),
            ),
        ],
      ),
    );
  }
}

/// Shortcut to the order this conversation is about.
class _OrderChip extends StatelessWidget {
  const _OrderChip();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final o = store.order;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Press(
          onTap: () => openPage<void>(context, const OrderPage()),
          radius: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                NIcon(NIcons.wrench, size: 15.6, color: c.primary),
                Flexible(
                  child: Text(
                    '${o.title} · ${context.l10n.orderStatus(o.status)} · ${context.l10n.pkr(o.amount)} · ${context.l10n.viewOrder}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: figtree(12, w: 600, color: c.primary),
                  ),
                ),
                NIcon(NIcons.right, size: 15.6, color: c.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.message);

  final MockMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = message;
    final width = MediaQuery.sizeOf(context).width - 32;
    switch (m.kind) {
      case MessageKind.day:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            m.text,
            textAlign: TextAlign.center,
            style: figtree(12, color: c.muted),
          ),
        );
      case MessageKind.system:
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * .9),
            child: Glass(
              radius: 12,
              dashed: true,
              fill: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Text(
                m.text,
                textAlign: TextAlign.center,
                style: figtree(13, lh: 1.4, color: c.muted),
              ),
            ),
          ),
        );
      case MessageKind.incoming || MessageKind.outgoing:
        final out = m.kind == MessageKind.outgoing;
        final color = out ? c.onPrimary : c.text;
        const r = Radius.circular(18), tail = Radius.circular(6);
        return Align(
          alignment: out ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * .78),
            child: Glass(
              corners: BorderRadius.only(
                topLeft: r,
                topRight: r,
                bottomLeft: out ? r : tail,
                bottomRight: out ? tail : r,
              ),
              fill: out ? c.primary : null,
              borderWidth: out ? 0 : 1,
              blur: out ? 0 : 18,
              saturation: 1,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(m.text, style: figtree(15, lh: 1.4, color: color)),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: out ? 15.6 : 15.4,
                      child: Opacity(
                        opacity: .7,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              out ? '${m.time} ' : m.time,
                              style: figtree(11, lh: 1.4, color: color),
                            ),
                            if (out)
                              for (var i = 0; i < (m.read ? 2 : 1); i++)
                                NIcon(NIcons.check, size: 14.3, color: color),
                          ],
                        ),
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
}
