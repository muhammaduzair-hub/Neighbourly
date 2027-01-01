import '../../core/state/live_list.dart';
import 'data/chat_repository.dart';

final chatStore = ChatStore();

/// The inbox, newest first. An open conversation follows from it.
class ChatStore extends LiveList<Chat> {
  @override
  Future<List<Chat>> fetch() => chatData.chats();

  @override
  Stream<void> changes() => chatData.changes();

  int get unread => items.fold(0, (n, c) => n + c.unread);

  Chat? withPerson(String id) =>
      items.where((c) => c.personId == id).firstOrNull;

  /// Shows a conversation as read before the server confirms it.
  void read(String personId) {
    final i = items.indexWhere((c) => c.personId == personId && c.unread > 0);
    if (i < 0) return;
    final c = items[i];
    items[i] = Chat(
      id: c.id,
      personId: c.personId,
      name: c.name,
      avatar: c.avatar,
      about: c.about,
      lastId: c.lastId,
      last: c.last,
      lastMine: c.lastMine,
      lastAt: c.lastAt,
      readAt: c.readAt,
    );
    notifyListeners();
  }

  void hidePerson(String id) => replace([
    for (final c in items)
      if (c.personId != id) c,
  ]);
}
