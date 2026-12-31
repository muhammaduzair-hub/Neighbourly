// Static sample data for UI development only. Replaced by repositories
// (data layer) when Supabase is wired in. Mirrors the prototype's sample
// content in design/prototype/index.html. Fields the UI can change are mutable.

class Comment {
  const Comment(this.who, this.text);
  final String who;
  final String text;
}

class MockPost {
  MockPost({
    required this.id,
    required this.who,
    required this.initials,
    required this.km,
    required this.when,
    required this.text,
    this.likes = 0,
    this.kind = 'post',
    this.media = false,
    List<Comment>? comments,
  }) : comments = comments ?? [];

  final int id;
  final String who;
  final String initials;
  final double km;
  final String when;
  final String text;
  final String kind; // help | event | post
  final bool media;
  final List<Comment> comments;
  int likes;
  bool liked = false;
}

class HelpResponse {
  HelpResponse(this.who, this.initials, this.text, this.status);
  final String who;
  final String initials;
  final String text;
  String status; // Offered | Accepted | Closed
}

class MockHelp {
  MockHelp({
    required this.id,
    required this.title,
    required this.cat,
    required this.km,
    required this.when,
    required this.who,
    required this.initials,
    required this.desc,
    required this.preferred,
    this.resolved = false,
    this.mine = false,
    required this.responses,
  });

  final int id;
  final String title;
  final String cat;
  final double km;
  final String when;
  final String who;
  final String initials;
  final String desc;
  final String preferred;
  final bool mine;
  final List<HelpResponse> responses;
  bool resolved;
}

class MockEvent {
  MockEvent({
    required this.title,
    required this.when,
    required this.where,
    required this.km,
    required this.host,
    required this.going,
    required this.limit,
    required this.visibility,
    required this.desc,
    required this.people,
    required this.comments,
    this.mine = false,
    this.rsvp = false,
    this.reminder = false,
  });

  String title;
  String when;
  final String where;
  final double km;
  final String host;
  final bool mine;
  final String visibility;
  final String desc;
  final List<String> people;
  final List<Comment> comments;
  int going;
  int limit;
  bool rsvp;
  bool reminder;
  bool cancelled = false;
  bool waitlisted = false;

  bool get full => going >= limit;
}

class Review {
  Review(this.who, this.stars, this.text, [this.reply]);
  final String who;
  final int stars;
  final String text;
  String? reply;
}

class MockService {
  MockService({
    required this.title,
    required this.area,
    required this.km,
    required this.price,
    required this.rating,
    required this.cat,
    this.fixed = false,
    this.rated = true,
    List<Review>? reviews,
  }) : reviews = reviews ?? [];

  final String title;
  final String area;
  final double km;
  final String price;
  final String rating;
  final String cat;
  final bool fixed;
  final bool rated;
  final List<Review> reviews;
}

class MockPerson {
  const MockPerson(
    this.name,
    this.about,
    this.km,
    this.summary,
    this.role,
    this.chat,
  );
  final String name;
  final String about;
  final double km;
  final String summary;
  final String role;
  final String chat;
}

enum MessageKind { incoming, outgoing, system, day }

class MockMessage {
  const MockMessage(this.kind, this.text, [this.time = '', this.read = false]);
  final MessageKind kind;
  final String text;
  final String time;
  final bool read;
}

class MockChat {
  MockChat({
    required this.key,
    required this.name,
    required this.initials,
    required this.last,
    required this.time,
    this.unread = 0,
    this.subtitle = '',
    this.hasOrder = false,
    List<MockMessage>? messages,
  }) : messages = messages ?? [];

  final String key;
  final String name;
  final String initials;
  final String subtitle;
  final bool hasOrder;
  final List<MockMessage> messages;
  String last;
  String time;
  int unread;
}

enum OrderStatus {
  requested('Requested'),
  quoted('Quoted'),
  accepted('Accepted'),
  scheduled('Scheduled'),
  inProgress('In progress'),
  completed('Completed'),
  reviewed('Reviewed'),
  declined('Declined'),
  cancelled('Cancelled');

  const OrderStatus(this.label);
  final String label;

  bool get ended => this == declined || this == cancelled;
}

class MockOrder {
  final title = 'Fuse board check';
  final who = 'Maple Electricians · Electrician';
  final meta = 'Requested Tue 15:58 · 1.8 km away';
  final desc =
      'Fuse board trips when the kettle is on. Needs a diagnosis and fix.';
  final amount = 4500;
  OrderStatus status = OrderStatus.quoted;
  String when = 'Sat 10:00';
  String declineReason = '';
}

/// Where a notification leads when tapped.
enum NotifTarget { order, chat, event, home }

class MockNotif {
  MockNotif(
    this.icon,
    this.text,
    this.when,
    this.target, {
    this.unread = false,
  });
  final String icon; // name of an NIcons value
  final String text;
  final String when;
  final NotifTarget target;
  bool unread;
}

class MockListing {
  MockListing({
    required this.title,
    required this.cat,
    required this.price,
    required this.cover,
    this.active = false,
    this.views = 0,
    this.requests = 0,
  });
  final String title;
  final String cat;
  final String price;
  final String cover;
  bool active;
  final int views;
  final int requests;
}

class MockRequest {
  const MockRequest({
    required this.who,
    required this.initials,
    required this.service,
    required this.when,
    required this.area,
    required this.note,
    required this.received,
  });
  final String who;
  final String initials;
  final String service;
  final String when;
  final String area;
  final String note;
  final String received;
}

List<MockPost> samplePosts() => [
  MockPost(
    id: 1,
    who: 'Ravi Patel',
    initials: 'RP',
    km: 0.4,
    when: '2h ago',
    text: 'Borrowing a drill for a shelf install this Saturday. Anyone nearby with one they could lend? I can bring coffee.',
    likes: 12,
    kind: 'help',
    comments: [
      const Comment(
        'Tom Walsh',
        'I have a drill set. Saturday morning works for me.',
      ),
    ],
  ),
  MockPost(
    id: 2,
    who: 'Nadia Sol',
    initials: 'NS',
    km: 3.2,
    when: '5h ago',
    text: 'Riverside walking group leaves 7am Sunday from the gate. All paces welcome.',
    likes: 31,
    kind: 'event',
    media: true,
    comments: [const Comment('Ravi Patel', 'Can we bring kids?')],
  ),
  MockPost(
    id: 3,
    who: 'Tom Walsh',
    initials: 'TW',
    km: 1.1,
    when: '1d ago',
    text: 'Recommendation: the electrician on Elm Rd fixed our fuse board in under an hour. Very fair price.',
    likes: 18,
  ),
];

List<MockHelp> sampleHelps() => [
  MockHelp(
    id: 1,
    title: 'Borrow a 4 m ladder for gutter cleaning',
    cat: 'Tools & DIY',
    km: 0.6,
    when: '3 h ago',
    who: 'Ravi Patel',
    initials: 'RP',
    desc: 'Need a 4 m ladder on Saturday morning for about an hour. Happy to bring coffee.',
    preferred: 'Sat 9:00',
    responses: [
      HelpResponse(
        'Tom Walsh',
        'TW',
        'I have a 3 m one. Will that reach?',
        'Offered',
      ),
    ],
  ),
  MockHelp(
    id: 2,
    title: 'Help moving a sofa up two floors',
    cat: 'Moving help',
    km: 3.4,
    when: '1 d ago',
    who: 'Nadia Sol',
    initials: 'NS',
    desc: 'Two people for about 30 minutes. Stairs, no lift.',
    preferred: 'Next weekend',
    responses: [],
  ),
  MockHelp(
    id: 3,
    title: 'Dog sitter for Friday evening',
    cat: 'Plants & pets',
    km: 0.4,
    when: '2 d ago',
    who: 'Amina Khan',
    initials: 'AK',
    desc: 'Walk and feed a friendly labrador for about 2 hours.',
    preferred: 'Fri 6 pm',
    resolved: true,
    mine: true,
    responses: [
      HelpResponse(
        'Ravi Patel',
        'RP',
        'Happy to help. I have done this before.',
        'Accepted',
      ),
    ],
  ),
];

List<MockEvent> sampleEvents() => [
  MockEvent(
    title: 'Sunday walking group',
    when: 'Sun 7:00 am',
    where: 'Riverside gate',
    km: 3.2,
    host: 'Nadia Sol',
    going: 14,
    limit: 20,
    visibility: 'Public',
    reminder: true,
    desc: 'An easy 5 km loop along the river. All paces welcome. We regroup at the café at the end for coffee.',
    people: ['NS', 'RP', 'AK', 'TW', 'MK'],
    comments: [
      const Comment('Ravi Patel', 'Can I bring my dog?'),
      const Comment('Nadia Sol', 'Yes, leashed please!'),
    ],
  ),
  MockEvent(
    title: 'Potluck dinner',
    when: 'Fri 7:00 pm',
    where: 'Maple Park hall',
    km: 0.6,
    host: 'Amina Khan',
    mine: true,
    going: 22,
    limit: 22,
    visibility: 'Members only',
    desc: 'Bring a dish to share. Tables, plates and drinks are provided. Kids welcome until 9 pm.',
    people: ['TW', 'AK', 'RP'],
    comments: [const Comment('Amina Khan', 'Vegetarian option?')],
  ),
];

List<MockService> sampleServices() => [
  MockService(
    title: 'Electrician — fuse boards & wiring',
    area: 'Elm Rd',
    km: 0.9,
    price: 'From Rs 2,000 · quote',
    rating: '4.9 (38)',
    cat: 'Electrician',
    reviews: [
      Review(
        'Ravi Patel',
        5,
        'Fixed the fuse board in under an hour. Clear price.',
      ),
      Review(
        'Nadia Sol',
        4,
        'Good work and tidy. Arrived a little late.',
        'Thanks Nadia, we are working on arrival times.',
      ),
    ],
  ),
  MockService(
    title: 'Home tutor — maths, ages 8–14',
    area: 'Riverside',
    km: 3.2,
    price: 'Rs 1,500 / hour',
    rating: '4.8 (12)',
    cat: 'Home tutor',
    fixed: true,
  ),
  MockService(
    title: 'Home chef — weekly meal prep',
    area: 'Maple Park',
    km: 0.4,
    price: 'Quote on request',
    rating: 'New',
    cat: 'Home chef',
    rated: false,
  ),
  MockService(
    title: 'Plumber — leaks and taps',
    area: 'Riverside',
    km: 4.6,
    price: 'From Rs 1,200 · quote',
    rating: '4.7 (21)',
    cat: 'Plumber',
  ),
  MockService(
    title: 'Deep cleaning — 2 bed flat',
    area: 'Maple Park',
    km: 1.8,
    price: 'Rs 3,000 fixed',
    rating: '4.6 (9)',
    cat: 'Cleaning',
    fixed: true,
  ),
];

const samplePeople = [
  MockPerson(
    'Ravi Patel',
    'Drill lender',
    0.4,
    'Helped 3 neighbours',
    'Helper',
    'ravi',
  ),
  MockPerson(
    'Nadia Sol',
    'Walking group',
    3.2,
    'Hosts 2 events',
    'Organiser',
    'nadia',
  ),
];

List<MockChat> sampleChats() => [
  MockChat(
    key: 'ravi',
    name: 'Ravi Patel',
    initials: 'RP',
    last: 'Yes, I have a drill. Saturday morning?',
    time: '9:41',
    unread: 2,
    subtitle: 'Help request · 0.4 km away',
    messages: [
      const MockMessage(MessageKind.day, 'Today'),
      const MockMessage(
        MessageKind.incoming,
        'Hi! I saw your post about the shelf. I have a drill you can borrow.',
        '9:38',
      ),
      const MockMessage(
        MessageKind.outgoing,
        'That would be great, thank you! Is Saturday morning ok?',
        '9:40',
        true,
      ),
      const MockMessage(
        MessageKind.incoming,
        'Yes, I have a drill. Saturday morning?',
        '9:41',
      ),
    ],
  ),
  MockChat(
    key: 'elec',
    name: 'Maple Electricians',
    initials: 'ME',
    last: 'Quote sent: Rs 4,500 fixed',
    time: 'Yesterday',
    unread: 1,
    subtitle: 'Service provider · Usually replies within 1 h',
    hasOrder: true,
    messages: [
      const MockMessage(MessageKind.day, 'Yesterday'),
      const MockMessage(
        MessageKind.outgoing,
        'Hi, our fuse board trips when the kettle is on. Can you take a look?',
        '16:02',
        true,
      ),
      const MockMessage(
        MessageKind.system,
        'Quote requested · Fuse board check',
      ),
      const MockMessage(
        MessageKind.incoming,
        'Quote sent: Rs 4,500 fixed, includes parts up to Rs 1,500. Valid for 7 days.',
        '16:40',
      ),
    ],
  ),
  MockChat(
    key: 'nadia',
    name: 'Nadia Sol',
    initials: 'NS',
    last: 'Thanks for coming on Sunday!',
    time: 'Mon',
    subtitle: 'Walking group · 3.2 km away',
    messages: [
      const MockMessage(MessageKind.day, 'Mon'),
      const MockMessage(
        MessageKind.incoming,
        'Thanks for coming on Sunday!',
        '8:15',
      ),
    ],
  ),
];

List<MockNotif> sampleNotifs() => [
  MockNotif(
    'wrench',
    'Maple Electricians quoted Rs 4,500 fixed for your fuse board check.',
    'Yesterday',
    NotifTarget.order,
    unread: true,
  ),
  MockNotif(
    'chat',
    'Ravi Patel: “Yes, I have a drill. Saturday morning?”',
    '9:41',
    NotifTarget.chat,
    unread: true,
  ),
  MockNotif(
    'cal',
    'Reminder: Sunday walking group starts at 7:00 am.',
    'Today',
    NotifTarget.event,
  ),
  MockNotif(
    'heart',
    'Nadia Sol and 30 others liked your post.',
    'Mon',
    NotifTarget.home,
  ),
  MockNotif(
    'star',
    'How was Maple Electricians? Leave a review.',
    'Mon',
    NotifTarget.order,
  ),
];

List<MockListing> sampleListings() => [
  MockListing(
    title: 'Fuse board check and minor electrical repairs',
    cat: 'Electrician',
    price: 'From Rs 2,000',
    cover: 'Maple Park, Riverside',
    active: true,
    views: 42,
    requests: 2,
  ),
  MockListing(
    title: 'Garden tidy and hedge trimming',
    cat: 'Cleaning',
    price: 'Quote on request',
    cover: 'Maple Park',
    views: 18,
    requests: 1,
  ),
];

List<MockRequest> sampleRequests() => [
  const MockRequest(
    who: 'Ravi Patel',
    initials: 'RP',
    service: 'Fuse board check',
    when: 'Sat 10:00 or Sun morning',
    area: 'Maple Park',
    note: 'Kettle trips the fuse. House is from the 1980s. Please bring a spare fuse set if you have one.',
    received: '2 h ago',
  ),
  const MockRequest(
    who: 'Nadia Sol',
    initials: 'NS',
    service: 'Garden tidy and hedge trimming',
    when: 'Next weekend',
    area: 'Riverside Society',
    note: 'Front and back garden, about half a day.',
    received: 'Yesterday',
  ),
];
