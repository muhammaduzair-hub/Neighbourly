// Static sample data for UI development only. Replaced by repositories
// (data layer) when Supabase is wired in. Mirrors the prototype's sample content.

class MockPost {
  const MockPost({
    required this.who,
    required this.initials,
    required this.km,
    required this.when,
    required this.text,
    required this.likes,
    required this.comments,
    required this.kind,
    this.media = false,
  });

  final String who;
  final String initials;
  final double km;
  final String when;
  final String text;
  final int likes;
  final int comments;
  final String kind; // help | event | post
  final bool media;
}

class MockService {
  const MockService({
    required this.name,
    required this.cat,
    required this.km,
    required this.price,
  });

  final String name;
  final String cat;
  final double km;
  final String price;
}

class MockChat {
  const MockChat({
    required this.name,
    required this.initials,
    required this.km,
    required this.preview,
    required this.time,
    this.unread = 0,
  });

  final String name;
  final String initials;
  final double km;
  final String preview;
  final String time;
  final int unread;
}

class MockMessage {
  const MockMessage({
    required this.fromMe,
    required this.text,
    required this.time,
  });

  final bool fromMe;
  final String text;
  final String time;
}

class MockNotif {
  const MockNotif({
    required this.text,
    required this.time,
    this.unread = false,
  });

  final String text;
  final String time;
  final bool unread;
}

const mockPosts = <MockPost>[
  MockPost(
    who: 'Ravi Patel',
    initials: 'RP',
    km: 0.4,
    when: '2h',
    text: 'Borrowing a drill for a shelf install this Saturday. Anyone nearby with one they could lend? I can bring coffee.',
    likes: 12,
    comments: 4,
    kind: 'help',
  ),
  MockPost(
    who: 'Nadia Sol',
    initials: 'NS',
    km: 3.2,
    when: '5h',
    text: 'Riverside walking group leaves 7am Sunday from the gate. All paces welcome.',
    likes: 31,
    comments: 9,
    kind: 'event',
    media: true,
  ),
  MockPost(
    who: 'Tom Walsh',
    initials: 'TW',
    km: 1.1,
    when: '1d',
    text: 'Recommendation: the electrician on Elm Rd fixed our fuse board in under an hour. Very fair price.',
    likes: 18,
    comments: 6,
    kind: 'post',
  ),
];

const mockServices = <MockService>[
  MockService(
    name: 'Elm Rd Electric',
    cat: 'Electrician',
    km: 1.1,
    price: 'Quote on request',
  ),
  MockService(
    name: 'Maple Clean Co.',
    cat: 'Cleaning',
    km: 1.8,
    price: 'Rs 1,500',
  ),
  MockService(
    name: 'Green Thumb Gardens',
    cat: 'Gardening',
    km: 2.6,
    price: 'Quote on request',
  ),
];

const mockChats = <MockChat>[
  MockChat(
    name: 'Ravi Patel',
    initials: 'RP',
    km: 0.4,
    preview: 'Yes, I have a drill. Saturday morning?',
    time: '9:41',
    unread: 2,
  ),
  MockChat(
    name: 'Nadia Sol',
    initials: 'NS',
    km: 3.2,
    preview: 'See you at the gate on Sunday.',
    time: 'Yesterday',
  ),
  MockChat(
    name: 'Tom Walsh',
    initials: 'TW',
    km: 1.1,
    preview: 'Sent you the electrician number.',
    time: 'Mon',
  ),
];

/// One thread per chat, keyed by chat name.
const mockThreads = <String, List<MockMessage>>{
  'Ravi Patel': [
    MockMessage(
      fromMe: false,
      text: 'Hi! Saw your request for a drill.',
      time: '9:30',
    ),
    MockMessage(
      fromMe: true,
      text: 'Yes please, just for one afternoon.',
      time: '9:32',
    ),
    MockMessage(
      fromMe: false,
      text: 'Yes, I have a drill. Saturday morning?',
      time: '9:41',
    ),
  ],
  'Nadia Sol': [
    MockMessage(
      fromMe: true,
      text: 'Are you still joining the Riverside walk?',
      time: 'Sat',
    ),
    MockMessage(
      fromMe: false,
      text: 'See you at the gate on Sunday.',
      time: 'Yesterday',
    ),
  ],
  'Tom Walsh': [
    MockMessage(
      fromMe: false,
      text: 'Sent you the electrician number.',
      time: 'Mon',
    ),
    MockMessage(
      fromMe: true,
      text: 'Thanks, I will call them this week.',
      time: 'Mon',
    ),
  ],
};

const mockNotifs = <MockNotif>[
  MockNotif(
    text: 'Ravi Patel replied to your help request.',
    time: '2h',
    unread: true,
  ),
  MockNotif(
    text: 'Nadia Sol: 9 people are going to the Riverside walk.',
    time: '5h',
    unread: true,
  ),
  MockNotif(
    text: 'Your booking with Elm Rd Electric is confirmed.',
    time: '1d',
  ),
];
