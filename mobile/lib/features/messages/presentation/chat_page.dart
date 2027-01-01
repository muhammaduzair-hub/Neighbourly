import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/data/once.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../chat_store.dart';
import '../data/chat_repository.dart';

/// The conversation with one neighbour. It exists on the server from the first
/// message on, which needs an [about]; without one it must exist already.
class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.personId,
    required this.name,
    this.avatar,
    this.about,
  });

  /// With whoever shared [x].
  ChatPage.about(NearbyItem x, {super.key})
    : personId = x.personId,
      name = x.who,
      avatar = x.avatar,
      about = x.about;

  final String personId;
  final String name;
  final String? avatar;
  final ChatAbout? about;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _scroll = ScrollController();
  late final AppLifecycleListener _life;
  String? _chatId;

  /// Oldest first. Null until it is loaded.
  List<ChatMessage>? _messages;
  bool _failed = false;
  bool _hasEarlier = false;
  bool _loadingEarlier = false;
  bool _fetching = false;
  bool _fetchAgain = false;

  /// On their way, and arrived but not in an answer from the server yet.
  final _sending = <ChatMessage>[];
  final _arrived = <String>{};

  /// Text of a message that failed to its id, so trying again cannot send it
  /// twice when it did get through.
  final _failedIds = <String, String>{};

  /// Messages go out one after the other, to arrive in order.
  Future<void> _queue = Future.value();
  bool _aboutSent = false;
  String? _readId;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _markRead);
    chatStore.addListener(_sync);
    if (!chatStore.loaded && !chatStore.loading) unawaited(chatStore.load());
    _sync();
  }

  @override
  void dispose() {
    chatStore.removeListener(_sync);
    _life.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The inbox knows the newest message of every conversation.
  void _sync() {
    final chat = chatStore.withPerson(widget.personId);
    setState(() {
      _chatId = chat?.id ?? _chatId;
      if (_messages != null) return;
      _failed = chat == null && chatStore.failed && !chatStore.loaded;
      if (chat == null && chatStore.loaded) _messages = [];
    });
    if (chat == null) return;
    if (!(_messages?.any((m) => m.id == chat.lastId) ?? false)) _fetch();
  }

  Future<void> _fetch() async {
    if (_fetching) {
      _fetchAgain = true;
      return;
    }
    _fetching = true;
    do {
      _fetchAgain = false;
      try {
        final fresh = await chatData.messages(_chatId!);
        if (!mounted) return;
        setState(() => _merge(fresh));
        _markRead();
      } on Failure {
        if (!mounted) return;
        setState(() => _failed = _messages == null);
      }
    } while (_fetchAgain);
    _fetching = false;
  }

  /// Puts the newest messages after the older ones on screen. When they do not
  /// touch, the older ones go, and can be loaded again from the gap.
  void _merge(List<ChatMessage> fresh) {
    _failed = false;
    final ids = {for (final m in fresh) m.id};
    _arrived.removeAll(ids);
    _sending.removeWhere((m) => ids.contains(m.id));
    final old = _messages ?? const [];
    final meet = fresh.isEmpty
        ? -1
        : old.indexWhere((m) => m.id == fresh.first.id);
    if (meet < 0) _hasEarlier = fresh.length == ChatRepository.pageSize;
    _messages = [
      if (meet > 0) ...old.take(meet),
      ...fresh,
      ...old.where((m) => _arrived.contains(m.id)),
    ];
  }

  Future<void> _loadEarlier() async {
    final first = _messages!.first;
    setState(() => _loadingEarlier = true);
    try {
      final page = await chatData.messages(_chatId!, before: first);
      if (!mounted) return;
      setState(() {
        if (_messages!.first.id != first.id) return;
        _messages = [...page, ..._messages!];
        _hasEarlier = page.length == ChatRepository.pageSize;
      });
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
    }
    if (mounted) setState(() => _loadingEarlier = false);
  }

  /// Only what was really on screen counts as read.
  void _markRead() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    final id = _messages?.where((m) => !m.mine).lastOrNull?.id;
    if (id == null || id == _readId) return;
    _readId = id;
    chatStore.read(widget.personId);
    unawaited(
      chatData.markRead(id).catchError((_) {
        _readId = null;
      }, test: (e) => e is Failure),
    );
  }

  /// Throws on failure, so the field gives the text back.
  Future<void> _send(String text) {
    final m = ChatMessage(
      id: _failedIds[text] ?? newId(),
      text: text,
      at: DateTime.now(),
      mine: true,
    );
    setState(() => _sending.add(m));
    if (_scroll.hasClients) _scroll.jumpTo(0);
    // The page may be closed before the answer is there.
    final page = Navigator.of(context).context;
    void tell(String said) {
      if (page.mounted) toast(page, said);
    }

    final notSent = context.l10n.messageNotSent(widget.name.split(' ').first);
    final before = signOuts;
    final sent = _queue.then((_) async {
      // Signed out while it waited: it must not go out from the next account.
      if (before == signOuts) await _deliver(m, () => tell(notSent));
    });
    _queue = sent.catchError((_) {});
    return sent;
  }

  Future<void> _deliver(ChatMessage m, VoidCallback tellNotSent) async {
    try {
      final id = await chatData.send(
        m.id,
        widget.personId,
        m.text,
        about: _aboutSent ? null : widget.about,
      );
      _aboutSent = true;
      _failedIds.remove(m.text);
      unawaited(chatStore.load());
      if (!mounted) return;
      setState(() {
        _chatId = id;
        _sending.remove(m);
        if (_messages?.any((x) => x.id == m.id) ?? false) return;
        _arrived.add(m.id);
        _messages = [...?_messages, m];
      });
    } on Failure catch (f) {
      _failedIds[m.text] = m.id;
      if (mounted) {
        setState(() => _sending.remove(m));
        toast(context, context.l10n.failure(f));
      } else {
        tellNotSent();
      }
      rethrow;
    }
  }

  Future<void> _options() async {
    final id = _chatId;
    final blocked = await showNeighbourMenu(
      context,
      type: id == null ? 'user' : 'conversation',
      id: id ?? widget.personId,
      authorId: widget.personId,
      who: widget.name,
    );
    if (blocked && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chat = chatStore.withPerson(widget.personId);
    final about = widget.about?.title ?? chat?.about;
    final messages = _messages;
    final readAt = chat?.readAt;
    final all = [...?messages, ..._sending];
    return _Thread(
      scroll: _scroll,
      name: widget.name,
      avatar: widget.avatar ?? chat?.avatar,
      subtitle: about == null ? null : l10n.via(about),
      trailing: NIconButton(
        icon: NIcons.dots,
        tooltip: l10n.conversationOptions,
        onPressed: _options,
      ),
      onSend: messages == null ? null : _send,
      children: [
        if (_failed)
          NEmptyState(
            message: l10n.messagesNotLoaded,
            action: NButton.ghost(
              label: l10n.tryAgain,
              expand: false,
              onPressed: () {
                setState(() => _failed = false);
                _chatId == null ? unawaited(chatStore.load()) : _fetch();
              },
            ),
          )
        else if (messages == null)
          const NLoading()
        else if (all.isEmpty)
          NEmptyState(message: l10n.firstMessage(widget.name.split(' ').first)),
        if (_loadingEarlier)
          const NLoading()
        else if (_hasEarlier)
          Center(child: NLink(l10n.loadEarlier, onTap: _loadEarlier)),
        for (final (i, m) in all.indexed) ...[
          if (i == 0 || !DateUtils.isSameDay(all[i - 1].at, m.at))
            _Note(l10n.chatDay(m.at)),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _Bubble(
              text: m.text,
              time: _sending.contains(m) ? l10n.sending : l10n.clock(m.at),
              out: m.mine,
              ticks: !m.mine || _sending.contains(m)
                  ? _Ticks.none
                  : readAt == null ||
                        m.at.isAfter(readAt) ||
                        _arrived.contains(m.id)
                  ? _Ticks.sent
                  : _Ticks.read,
            ),
          ),
        ],
      ],
    );
  }
}

/// Header, messages and the field to write in.
class _Thread extends StatelessWidget {
  const _Thread({
    required this.scroll,
    required this.name,
    required this.onSend,
    required this.children,
    this.avatar,
    this.subtitle,
    this.trailing,
  });

  final ScrollController scroll;
  final String name;
  final String? avatar;
  final String? subtitle;
  final Widget? trailing;

  /// Null while it is not known what was written before.
  final FutureOr<void> Function(String text)? onSend;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onSend = this.onSend;
    return SubPage(
      controller: scroll,
      fromEnd: true,
      heading: Row(
        spacing: 10,
        children: [
          NAvatar(initials: initialsOf(name), photo: avatar, size: 34),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NName(name),
                if (subtitle != null) NMeta(subtitle!, ellipsis: true),
              ],
            ),
          ),
        ],
      ),
      trailing: trailing,
      bottomBar: onSend == null
          ? null
          : ClipRect(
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
                    onSend: onSend,
                  ),
                ),
              ),
            ),
      children: children,
    );
  }
}

/// The day, between messages.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: figtree(12, color: context.colors.muted),
    ),
  );
}

/// How far an own message got.
enum _Ticks { none, sent, read }

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.time,
    required this.out,
    this.ticks = _Ticks.none,
  });

  final String text;
  final String time;
  final bool out;
  final _Ticks ticks;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width - 32;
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
                Text(text, style: figtree(15, lh: 1.4, color: color)),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: out ? 15.6 : 15.4),
                  child: Opacity(
                    opacity: .7,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          ticks == _Ticks.none ? time : '$time ',
                          style: figtree(11, lh: 1.4, color: color),
                        ),
                        if (ticks != _Ticks.none)
                          Semantics(
                            label: ticks == _Ticks.read
                                ? context.l10n.messageRead
                                : context.l10n.messageSent,
                            child: Row(
                              children: [
                                for (var i = 0; i < ticks.index; i++)
                                  NIcon(NIcons.check, size: 14.3, color: color),
                              ],
                            ),
                          ),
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
