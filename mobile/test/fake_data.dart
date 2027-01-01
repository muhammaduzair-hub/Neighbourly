import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:neighbourly/core/data/area.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/data/activity_repository.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

/// Amina's profile. The next call fails with [failure] when it is set.
class FakeProfiles implements ProfileRepository {
  final calls = <String>[];
  Failure? failure;
  bool hasArea = true;
  String name = 'Amina Khan';
  Map<String, bool> settings = {
    'showEvents': true,
    'showRating': true,
    for (final kind in newsKinds) 'news.$kind': true,
  };

  /// The way the database shortens it.
  String get _shown {
    final words = name.split(' ');
    return settings['fullName'] == true || words.length == 1
        ? name
        : '${words.first} ${words.last[0]}.';
  }

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<Profile> load() async {
    await _call('load');
    return Profile(
      name: name,
      shownName: _shown,
      settings: settings,
      bio: 'Dog walker, gardener, and always up for a Sunday cricket match.',
      city: 'Lahore',
      hood: 'Maple Park',
      hasArea: hasArea,
      workDays: {1, 2, 3, 4, 5, 6},
      memberSince: 2025,
    );
  }

  @override
  Future<Map<String, String>> blocked() async => {};
  @override
  Future<String> save({
    required String name,
    required String bio,
    required String city,
    required String hood,
  }) async {
    await _call('save $name|$bio|$city|$hood');
    this.name = name;
    return _shown;
  }

  @override
  Future<void> saveAvatar(String? path) => _call('saveAvatar $path');
  @override
  Future<String> saveSettings(Map<String, bool> on) async {
    final list = [
      for (final MapEntry(:key, :value) in on.entries)
        if (value) key,
    ];
    await _call('saveSettings ${list.join(' ')}');
    settings = on;
    return _shown;
  }

  @override
  Future<void> deleteAccount() => _call('deleteAccount');

  @override
  Future<Map<String, dynamic>> export() async {
    await _call('export');
    return {
      'profile': {'full_name': name},
      'photos': ['me/a.jpg'],
    };
  }

  @override
  Future<void> saveWorkDays(Set<int> days) => _call('saveWorkDays $days');
  @override
  Future<void> saveRadius(int km) => _call('saveRadius $km');
  @override
  Future<void> saveArea(Area area) => _call('saveArea ${area.lat} ${area.lng}');
  @override
  Future<void> block(String id) => _call('block $id');
  @override
  Future<void> unblock(String id) => _call('unblock $id');
  @override
  Future<Map<String, String>> muted() async => {};
  @override
  Future<void> mute(String id, {int? hours}) => _call('mute $id $hours');
  @override
  Future<void> unmute(String id) => _call('unmute $id');
}

/// Three neighbours' posts. The next call fails with [failure] when it is set.
class FakeFeed implements FeedRepository {
  /// The ids new things were sent with.
  final keys = <String?>[];
  final calls = <String>[];
  Failure? failure;

  late final posts = [
    _post(3, 'Tom Walsh', 1.1, 'The electrician on Elm Rd was quick.', 26),
    _post(2, 'Nadia Sol', 3.2, 'Walking group leaves 7am Sunday.', 5),
    _post(1, 'Ravi Patel', .4, 'Can anyone lend a drill on Saturday?', 2),
  ];

  static Post _post(int id, String who, double km, String text, int hours) =>
      Post(
        id: 'p$id',
        authorId: 'u$id',
        who: who,
        km: km,
        text: text,
        likes: 12,
        comments: id == 3 ? 0 : 1,
        media: [for (var i = 1; i < id; i++) 'u$id/$i'],
        at: DateTime.now().subtract(Duration(hours: hours)),
      );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<List<Post>> page({Post? after}) async {
    await _call('page ${after?.id}');
    return after == null ? [...posts] : [];
  }

  @override
  Future<Post?> one(String id) async {
    await _call('one $id');
    return [...posts, ...older].where((p) => p.id == id).firstOrNull;
  }

  /// Not on the first page.
  final older = [_post(9, 'Amina Khan', 0, 'Free plant pots', 200)];

  @override
  Future<Post> publish(
    String who,
    String text, [
    List<String> media = const [],
    String? key,
  ]) async {
    keys.add(key);
    await _call('publish $text $media');
    return Post(
      id: key ?? 'new',
      authorId: 'me',
      who: who,
      text: text,
      media: media,
      at: DateTime.now(),
      mine: true,
    );
  }

  @override
  Future<void> edit(String id, String text) => _call('edit $id $text');
  @override
  Future<void> delete(String id) => _call('delete $id');
  @override
  Future<void> setLike(String id, {required bool on}) => _call('like $id $on');
  @override
  Future<void> setSaved(String id, {required bool on}) => _call('save $id $on');
  @override
  Future<List<Post>> saved() async {
    await _call('saved');
    return [
      _post(3, 'Tom Walsh', 1.1, 'The electrician on Elm Rd.', 26)
        ..saved = true,
    ];
  }

  @override
  Future<List<PostComment>> comments(String postId) async {
    await _call('comments $postId');
    return postId == 'p3'
        ? []
        : [const PostComment(id: 'c1', who: 'Ravi Patel', text: 'Me too.')];
  }

  @override
  Future<PostComment> addComment(
    String postId,
    String who,
    String text, [
    String? key,
  ]) async {
    keys.add(key);
    await _call('addComment $postId $text');
    return PostComment(id: 'c$text', who: who, text: text, mine: true);
  }

  @override
  Future<void> deleteComment(String id) => _call('deleteComment $id');
  @override
  Future<void> report(String type, String id, String reason) =>
      _call('report $type $id $reason');
}

/// One grey pixel.
final tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Stores nothing. The upload after [failAfter] more fails once.
class FakePhotos implements PhotoRepository {
  int uploads = 0;
  int? failAfter;
  final removed = <String>[];

  @override
  Future<String> upload(Uint8List jpeg) async {
    if (failAfter == uploads) {
      failAfter = null;
      throw Failure.offline;
    }
    return 'me/${++uploads}';
  }

  @override
  Future<Uint8List> download(String path) async => tinyPng;
  @override
  Future<void> remove(String path) async => removed.add(path);

  int cleanups = 0;
  @override
  Future<void> removeUnused() async => cleanups++;

  /// Everything was removed, unless it fails with [removeFailure].
  bool allRemoved = false;
  Failure? removeFailure;

  /// Whether one is reported, so it stays as long as the account.
  bool kept = false;
  @override
  Future<bool> removeAll() async {
    final f = removeFailure;
    removeFailure = null;
    if (f != null) throw f;
    allRemoved = !kept;
    kept = false;
    return allRemoved;
  }
}

/// Two neighbours' requests and a resolved one of Amina's. Changes are kept,
/// the way the database would. The next call fails with [failure].
class FakeHelp implements HelpRepository {
  final calls = <String>[];
  Failure? failure;

  final rows = <String, HelpRequest>{
    for (final h in [
      _help(
        'h1',
        'Ravi Patel',
        .6,
        'Tools & DIY',
        'Borrow a 4 m ladder for gutter cleaning',
      ),
      _help(
        'h2',
        'Nadia Sol',
        3.4,
        'Moving help',
        'Help moving a sofa up two floors',
      ),
      _help(
        'h3',
        'Amina Khan',
        0,
        'Plants & pets',
        'Dog sitter for Friday evening',
        mine: true,
      ),
    ])
      h.id: h,
  };
  final answers = <String, List<HelpOffer>>{
    'h1': [_offer('tom', 'Tom Walsh', 'I have a 3 m one. Will that reach?')],
    'h2': [],
    'h3': [
      _offer('ravi', 'Ravi Patel', 'Happy to help. I have done this before.'),
      _offer('tom', 'Tom Walsh', 'I am free on Friday.'),
    ],
  };

  static HelpOffer _offer(String id, String who, String text) =>
      HelpOffer(helperId: id, who: who, text: text);

  static HelpRequest _help(
    String id,
    String who,
    double km,
    String category,
    String title, {
    bool mine = false,
  }) => HelpRequest(
    id: id,
    authorId: mine ? 'me' : 'u$id',
    who: who,
    since: 2025,
    title: title,
    category: category,
    text: 'It takes about an hour. Happy to bring coffee.',
    media: ['u$id/1'],
    preferred: DateTime(2027, 1, 2, 9),
    at: DateTime.now().subtract(const Duration(hours: 3)),
    km: km,
    mine: mine,
  );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  void _set(
    String id, {
    String? helperId,
    String? address,
    bool? resolved,
    bool? thanked,
    bool? offered,
  }) {
    final h = rows[id]!;
    rows[id] = HelpRequest(
      id: h.id,
      authorId: h.authorId,
      who: h.who,
      since: h.since,
      title: h.title,
      category: h.category,
      text: h.text,
      media: h.media,
      preferred: h.preferred,
      at: h.at,
      km: h.km,
      mine: h.mine,
      helperId: helperId ?? h.helperId,
      address: address ?? h.address,
      resolved: resolved ?? h.resolved,
      thanked: thanked ?? h.thanked,
      offered: offered ?? h.offered,
      chosenMe: (helperId ?? h.helperId) == 'me',
      responses: answers[id]!.length,
    );
  }

  @override
  Future<List<HelpRequest>> nearby() async {
    await _call('nearby');
    for (final id in rows.keys) {
      _set(id);
    }
    return [...rows.values];
  }

  @override
  Future<HelpRequest?> one(String id) async => rows[id];
  @override
  Future<List<HelpOffer>> offers(String id) async {
    await _call('offers $id');
    return [...?answers[id]];
  }

  @override
  Future<String> ask({
    required String title,
    required String category,
    required String text,
    DateTime? preferred,
    List<String> media = const [],
    String? key,
  }) async {
    await _call('ask $title|$category|$text|$media');
    answers['new'] = [];
    rows['new'] = _help('new', 'Amina Khan', 0, category, title, mine: true);
    return 'new';
  }

  @override
  Future<void> offer(String id, String text) async {
    await _call('offer $id $text');
    answers[id]!.add(_offer('me', 'Amina Khan', text));
    _set(id, offered: true);
  }

  @override
  Future<void> withdraw(String id) async {
    await _call('withdraw $id');
    answers[id]!.removeWhere((o) => o.helperId == 'me');
    _set(id, offered: false);
  }

  /// As if the author chose me.
  void chooseMe(String id, String address) =>
      _set(id, helperId: 'me', address: address, offered: true);

  @override
  Future<void> choose(String id, String helperId, String? address) async {
    await _call('choose $id $helperId $address');
    _set(id, helperId: helperId, address: address);
  }

  @override
  Future<void> resolve(String id) async {
    await _call('resolve $id');
    _set(id, resolved: true);
  }

  @override
  Future<void> thank(String id) async {
    await _call('thank $id');
    _set(id, thanked: true);
  }

  @override
  Future<void> delete(String id) async {
    await _call('delete $id');
    rows.remove(id);
  }
}

/// A walk with places left, a full dinner, and Amina's own quiz. Changes are
/// kept. The next call fails with [failure] when it is set.
class FakeEvents implements EventRepository {
  /// The ids new things were sent with.
  final keys = <String?>[];
  final calls = <String>[];
  Failure? failure;

  final rows = <String, NearbyEvent>{
    for (final e in [
      _event('e1', 'Nadia Sol', 'Sunday walking group', 2, 20, 14),
      _event('e2', 'Ravi Patel', 'Potluck dinner', 3, 22, 22),
      _event('e3', 'Amina Khan', 'Quiz night', 30, 8, 1, place: 1),
    ])
      e.id: e,
  };

  static NearbyEvent _event(
    String id,
    String host,
    String title,
    int days,
    int limit,
    int going, {
    int place = 0,
    DateTime? at,
    String area = 'Riverside gate',
    String? address,
    bool cancelled = false,
  }) => NearbyEvent(
    id: id,
    hostId: host == 'Amina Khan' ? 'me' : 'u$id',
    host: host,
    title: title,
    text: 'All paces welcome. We regroup at the café at the end for coffee.',
    area: area,
    address: address ?? (place > 0 && place <= limit ? 'River Rd 5' : null),
    cover: id == 'e1' ? 'ue1/1' : null,
    at: at ?? DateTime.now().add(Duration(days: days)),
    limit: limit,
    going: going,
    place: place,
    km: host == 'Amina Khan' ? 0 : 3.2,
    cancelled: cancelled,
    mine: host == 'Amina Khan',
  );

  void set(String id, {int? going, int? place, bool cancelled = false}) {
    final e = rows[id]!;
    rows[id] = _event(
      id,
      e.host,
      e.title,
      0,
      e.limit,
      going ?? e.going,
      place: place ?? e.place,
      at: e.at,
      area: e.area,
      cancelled: cancelled,
    );
  }

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<List<NearbyEvent>> nearby() async {
    await _call('nearby');
    return [...rows.values];
  }

  @override
  Future<NearbyEvent?> one(String id) async => rows[id];

  @override
  Future<String> create({
    required String title,
    required String text,
    required String area,
    required String address,
    required DateTime at,
    required int limit,
    String? cover,
    String? key,
  }) async {
    await _call('create $title|$area|$address|$limit|$cover');
    rows['new'] = _event('new', 'Amina Khan', title, 1, limit, 1, place: 1);
    return 'new';
  }

  @override
  Future<void> edit(
    String id, {
    required String title,
    required String area,
    required String address,
    required DateTime at,
    required int limit,
  }) => _call('edit $id $title|$area|$address|$limit');

  @override
  Future<void> cancel(String id) async {
    await _call('cancel $id');
    set(id, cancelled: true);
  }

  @override
  Future<void> join(String id) async {
    await _call('join $id');
    final e = rows[id]!;
    set(id, going: e.full ? e.going : e.going + 1, place: e.going + 1);
  }

  @override
  Future<void> leave(String id) async {
    await _call('leave $id');
    final e = rows[id]!;
    set(id, going: e.waiting ? e.going : e.going - 1, place: 0);
  }

  @override
  Future<List<EventPerson>> people(String id) async => const [
    EventPerson('Nadia Sol', 'nadia/1'),
    EventPerson('Ravi Patel'),
    EventPerson('Tom Walsh'),
    EventPerson('Amina Khan'),
    EventPerson('Mina Karim'),
    EventPerson('Sam Reed'),
  ];

  @override
  Future<List<PostComment>> comments(String id) async {
    await _call('comments $id');
    return id == 'e1'
        ? const [
            PostComment(
              id: 'c1',
              who: 'Ravi Patel',
              text: 'Can I bring a dog?',
            ),
            PostComment(
              id: 'c2',
              who: 'Amina Khan',
              text: 'Me too',
              mine: true,
            ),
          ]
        : const [];
  }

  @override
  Future<PostComment> addComment(
    String id,
    String who,
    String text, [
    String? key,
  ]) async {
    keys.add(key);
    await _call('addComment $id $text');
    return PostComment(id: 'c$text', who: who, text: text, mine: true);
  }

  @override
  Future<void> deleteComment(String commentId) =>
      _call('deleteComment $commentId');
}

/// A conversation with Ravi (two unread) and one with Nadia. [receive] acts as
/// the other person. The next call fails with [failure] when it is set.
class FakeChats implements ChatRepository {
  final calls = <String>[];
  Failure? failure;

  /// When set, sending waits for it.
  Completer<void>? hold;
  final _changes = StreamController<void>.broadcast();
  final names = {'uh1': 'Ravi Patel', 'nadia': 'Nadia Sol'};
  final reads = <String, DateTime>{};
  final readByMe = <String, String>{};
  final threads = <String, List<ChatMessage>>{
    'nadia': [_msg('n1', 'Thanks for coming on Sunday!', days: 3)],
    'uh1': [
      _msg('r1', 'Is it free on Saturday?', days: 1, mine: true),
      _msg('r2', 'Yes, it is.', days: 1, minutes: -1),
      _msg('r3', 'Shall I bring the ladder over?'),
    ],
  };

  static ChatMessage _msg(
    String id,
    String text, {
    int days = 0,
    int minutes = 0,
    bool mine = false,
  }) => ChatMessage(
    id: id,
    text: text,
    at: DateTime.now().subtract(Duration(days: days, minutes: minutes)),
    mine: mine,
  );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  void changed() => _changes.add(null);

  void receive(String person, String id, String text) {
    threads[person] = [...?threads[person], _msg(id, text)];
    changed();
  }

  int _unread(String person) {
    final list = threads[person]!;
    final read = list.indexWhere((m) => m.id == readByMe[person]);
    return list.skip(read + 1).where((m) => !m.mine).length;
  }

  @override
  Stream<void> changes() => _changes.stream;

  @override
  Future<List<Chat>> chats() async {
    await _call('chats');
    return [
      for (final MapEntry(key: person, value: list) in threads.entries)
        Chat(
          id: person,
          personId: person,
          name: names[person] ?? 'Tom Walsh',
          about: person == 'uh1' ? 'Borrow a 4 m ladder' : null,
          lastId: list.last.id,
          last: list.last.text,
          lastMine: list.last.mine,
          lastAt: list.last.at,
          unread: _unread(person),
          readAt: reads[person],
        ),
    ]..sort((a, b) => b.lastAt.compareTo(a.lastAt));
  }

  @override
  Future<List<ChatMessage>> messages(
    String chatId, {
    ChatMessage? before,
  }) async {
    await _call('messages $chatId${before == null ? '' : ' ${before.id}'}');
    var list = threads[chatId]!;
    if (before != null) {
      list = list.sublist(0, list.indexWhere((m) => m.id == before.id));
    }
    final skip = list.length - ChatRepository.pageSize;
    return list.sublist(skip < 0 ? 0 : skip);
  }

  @override
  Future<String> send(
    String id,
    String personId,
    String text, {
    ChatAbout? about,
  }) async {
    await hold?.future;
    await _call('send $personId $text ${about?.type}');
    final list = threads[personId] ??= [];
    if (!list.any((m) => m.id == id)) {
      threads[personId] = [
        ...list,
        ChatMessage(id: id, text: text, at: DateTime.now(), mine: true),
      ];
    }
    return personId;
  }

  @override
  Future<void> markRead(String messageId) async {
    await _call('markRead $messageId');
    for (final MapEntry(key: person, value: list) in threads.entries) {
      if (list.any((m) => m.id == messageId)) readByMe[person] = messageId;
    }
  }
}

/// Four things that happened, two of them unread. The next call fails with
/// [failure] when it is set.
class FakeActivity implements ActivityRepository {
  final calls = <String>[];
  Failure? failure;
  final _changes = StreamController<void>.broadcast();

  late var rows = [
    row('a1', 'offer', 'help', 'h3', 'Dog sitter for Friday evening', 1),
    row('a2', 'comment', 'post', 'p9', 'Free plant pots', 2),
    row(
      'a3',
      'changed',
      'event',
      'e1',
      'Sunday walking group',
      30,
      who: null,
      mine: false,
      read: true,
    ),
    row('a4', 'joined', 'event', 'e3', 'Quiz night', 50, read: true),
  ];

  static Activity row(
    String id,
    String kind,
    String type,
    String itemId,
    String title,
    int hours, {
    String? who = 'Ravi Patel',
    bool mine = true,
    bool read = false,
  }) => Activity(
    id: id,
    kind: kind,
    type: type,
    itemId: itemId,
    title: title,
    who: who,
    mine: mine,
    read: read,
    at: DateTime.now().subtract(Duration(hours: hours)),
  );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  /// Something new, the way the server tells it.
  void happened(Activity a) {
    rows = [a, ...rows];
    _changes.add(null);
  }

  @override
  Stream<void> changes() => _changes.stream;

  @override
  Future<List<Activity>> list() async {
    await _call('list');
    return [...rows];
  }

  @override
  Future<void> markRead(DateTime upTo, {String? id}) async {
    await _call('markRead $id');
    rows = [
      for (final a in rows)
        (id == null || a.id == id) && !a.at.isAfter(upTo) ? a.asRead() : a,
    ];
  }
}

/// Two neighbours' services, and one of Amina's with a hidden copy. Changes
/// are kept. The next call fails with [failure] when it is set.
class FakeServices implements ServiceRepository {
  final calls = <String>[];
  Failure? failure;

  final rows = <Service>[
    _service('s1', 'Electrician: fuse boards', 'Electrician', null, 4.5),
    _service('s2', 'Deep cleaning', 'Cleaning', 3000, null),
    _service('s3', 'Maths tutor', 'Home tutor', 1500, 4, mine: true),
    _service('s4', 'Piano', 'Home tutor', null, 4, mine: true, active: false),
  ];

  static Service _service(
    String id,
    String title,
    String category,
    int? price,
    double? rating, {
    bool mine = false,
    bool active = true,
    String text = 'Checks, repairs and advice.',
    int radiusKm = 5,
  }) => Service(
    id: id,
    providerId: mine ? 'me' : 'u$id',
    who: mine ? 'Amina K.' : 'Omar Aziz',
    area: 'Elm Rd',
    title: title,
    category: category,
    text: text,
    price: price,
    radiusKm: radiusKm,
    rating: rating,
    reviews: rating == null ? 0 : 2,
    media: id == 's1' ? ['us1/1'] : [],
    km: mine ? 0 : .9,
    active: active,
    mine: mine,
  );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<List<Service>> nearby() async {
    await _call('nearby');
    return [...rows];
  }

  @override
  Future<List<ServiceReview>> reviews(String providerId) async {
    await _call('reviews $providerId');
    return const [
      ServiceReview(
        orderId: 'o8',
        who: 'Ravi P.',
        stars: 5,
        text: 'Fixed the fuse board in under an hour.',
      ),
      ServiceReview(
        orderId: 'o9',
        who: 'Nadia S.',
        stars: 4,
        text: 'Good work and tidy. Arrived a little late.',
        reply: 'Thanks Nadia, we are working on arrival times.',
      ),
    ];
  }

  @override
  Future<void> save({
    String? id,
    required String title,
    required String category,
    required String text,
    required int? price,
    required int radiusKm,
    List<String> media = const [],
    bool active = true,
    String? key,
  }) async {
    await _call(
      'save $id|$title|$category|$text|$price|$radiusKm|$media|$active',
    );
    final i = rows.indexWhere((s) => s.id == id);
    final s = _service(
      id ?? 'new',
      title,
      category,
      price,
      4,
      mine: true,
      active: i < 0 ? active : rows[i].active,
      text: text,
      radiusKm: radiusKm,
    );
    i < 0 ? rows.insert(0, s) : rows[i] = s;
  }

  @override
  Future<void> setActive(String id, {required bool on}) =>
      _call('setActive $id $on');
  @override
  Future<void> delete(String id) async {
    await _call('delete $id');
    rows.removeWhere((s) => s.id == id);
  }
}

/// A quote for Amina, and a request she got. Steps are made the way the
/// database would, without its checks. The next call fails with [failure].
class FakeOrders implements OrderRepository {
  final calls = <String>[];
  Failure? failure;
  final _changes = StreamController<void>.broadcast();

  late var rows = [
    order('o1', OrderStatus.quoted, amount: 4500, included: 'Parts, labour'),
    order('o2', OrderStatus.requested, selling: true),
  ];

  static ServiceOrder order(
    String id,
    OrderStatus status, {
    bool selling = false,
    int? amount,
    String? included,
    String? reason,
    int quotes = 1,
    DateTime? quoteUntil,
    DateTime? scheduledAt,
    int? stars,
    String? review,
    String? reply,
    bool lastMine = false,
    Set<int> workDays = const {1, 2, 3, 4, 5, 6, 7},
  }) => ServiceOrder(
    workDays: workDays,
    id: id,
    listingId: selling ? 's3' : 's1',
    title: selling ? 'Maths tutor' : 'Electrician: fuse boards',
    note: 'The fuse board trips when the kettle is on.',
    day: DateTime(2027, 1, 9),
    part: 'morning',
    status: status,
    otherId: selling ? 'u1' : 'us1',
    other: selling ? 'Ravi Patel' : 'Omar Aziz',
    otherArea: 'Elm Rd',
    amount: amount,
    included: included,
    quotes: status == OrderStatus.requested ? 0 : quotes,
    quoteUntil: quoteUntil ?? DateTime.now().add(const Duration(days: 6)),
    scheduledAt: scheduledAt,
    reason: reason,
    selling: selling,
    stars: stars,
    review: review,
    reply: reply,
    steps: [
      OrderStep(
        OrderStatus.requested,
        DateTime(2026, 12, 30, 15, 58),
        mine: !selling,
      ),
      if (status != OrderStatus.requested)
        OrderStep(status, DateTime(2026, 12, 30, 16, 40), mine: lastMine),
    ],
  );

  Future<void> _call(String name) async {
    calls.add(name);
    final f = failure;
    failure = null;
    if (f != null) throw f;
  }

  @override
  Future<List<ServiceOrder>> mine() async => [...rows];

  @override
  Future<void> request(
    String id,
    String listingId, {
    required DateTime day,
    required String part,
    required int? price,
    String? note,
  }) async {
    await _call('request $listingId $part $note|$price');
    rows.insert(0, order(id, OrderStatus.requested));
  }

  /// Puts the order into this state.
  void set(ServiceOrder o) => rows[rows.indexWhere((x) => x.id == o.id)] = o;

  @override
  Future<void> act(
    String id,
    OrderAction action, {
    int? amount,
    String? text,
    DateTime? at,
  }) async {
    await _call('${action.name} $id $amount $text ${at?.hour}');
    final o = rows.firstWhere((x) => x.id == id);
    set(
      order(
        id,
        switch (action) {
          OrderAction.quote => OrderStatus.quoted,
          OrderAction.accept => OrderStatus.accepted,
          OrderAction.decline => OrderStatus.declined,
          OrderAction.cancel => OrderStatus.cancelled,
          OrderAction.schedule => OrderStatus.scheduled,
          OrderAction.start => OrderStatus.inProgress,
          OrderAction.complete => OrderStatus.completed,
        },
        selling: o.selling,
        amount: amount ?? o.amount,
        reason: text,
        scheduledAt: at ?? o.scheduledAt,
        lastMine: true,
      ),
    );
  }

  @override
  Future<void> review(String id, int stars, String text, {bool? again}) async {
    await _call('review $id $stars $text $again');
    set(order(id, OrderStatus.reviewed, amount: 1, stars: stars, review: text));
  }

  @override
  Future<void> reply(String id, String text) => _call('reply $id $text');
  @override
  Stream<void> changes() => _changes.stream;
}
