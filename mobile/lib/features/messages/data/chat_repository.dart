import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/live.dart';

/// What a conversation starts from: a post, help request or event that the
/// other person shared, or my own request when they offered to help.
class ChatAbout {
  const ChatAbout(this.type, this.id, this.title);

  /// post, help, event or order.
  final String type;
  final String id;
  final String title;
}

/// One conversation in the inbox.
class Chat {
  const Chat({
    required this.id,
    required this.personId,
    required this.name,
    required this.lastId,
    required this.last,
    required this.lastAt,
    this.avatar,
    this.about,
    this.lastMine = false,
    this.unread = 0,
    this.readAt,
  });

  final String id;
  final String personId;
  final String name;
  final String? avatar;

  /// Title of the item it started from. Null once that is deleted.
  final String? about;
  final String lastId;
  final String last;
  final bool lastMine;
  final DateTime lastAt;
  final int unread;

  /// The other person read everything up to here.
  final DateTime? readAt;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.at,
    this.mine = false,
  });

  final String id;
  final String text;
  final DateTime at;
  final bool mine;
}

/// Set by initBackend. Tests put a fake here.
late ChatRepository chatData;

/// Conversations between two neighbours. The database decides who can write to
/// whom.
class ChatRepository {
  ChatRepository(this._db);

  static const pageSize = 30;

  final SupabaseClient _db;

  /// Newest first.
  // ponytail: the newest 100; page them like posts when someone has more.
  Future<List<Chat>> chats() => guard(() async {
    final me = _db.me;
    final rows = await _db
        .from('my_conversations')
        .select()
        .order('last_at')
        .limit(100);
    return [
      for (final r in rows)
        Chat(
          id: r['id'] as String,
          personId: r['other_id'] as String,
          name: r['other_name'] as String,
          avatar: r['other_avatar'] as String?,
          about: r['about_title'] as String?,
          lastId: r['last_id'] as String,
          last: r['last_body'] as String,
          lastMine: r['last_sender_id'] == me,
          lastAt: DateTime.parse(r['last_at'] as String).toLocal(),
          unread: r['unread'] as int,
          readAt: DateTime.tryParse(r['other_read_at'] as String? ?? ''),
        ),
    ];
  });

  /// The newest messages, or the ones before [before]. Oldest first.
  Future<List<ChatMessage>> messages(String chatId, {ChatMessage? before}) =>
      guard(() async {
        final me = _db.me;
        var query = _db
            .from('messages')
            .select('id, sender_id, body, created_at')
            .eq('conversation_id', chatId);
        if (before != null) {
          query = query.lt('created_at', before.at.toUtc().toIso8601String());
        }
        final rows = await query.order('created_at').limit(pageSize);
        return [
          for (final r in rows.reversed)
            ChatMessage(
              id: r['id'] as String,
              text: r['body'] as String,
              at: DateTime.parse(r['created_at'] as String).toLocal(),
              mine: r['sender_id'] == me,
            ),
        ];
      });

  /// Returns the id of the conversation. Sending the same [id] again is
  /// harmless. [about] is needed for the first message to someone.
  Future<String> send(
    String id,
    String personId,
    String text, {
    ChatAbout? about,
  }) => guard(
    () => _db.rpc<String>(
      'send_message',
      params: {
        'p_id': id,
        'p_to': personId,
        'p_body': text,
        'p_about_type': about?.type,
        'p_about_id': about?.id,
      },
    ),
  );

  /// Marks this message and everything before it as read by me.
  Future<void> markRead(String messageId) => guard(
    () => _db.rpc<void>('mark_read', params: {'p_message_id': messageId}),
  );

  /// Fires when something in my conversations changed.
  Stream<void> changes() => _db.live(
    'my-conversations',
    inserts: ['messages'],
    updates: ['conversations'],
  );
}
