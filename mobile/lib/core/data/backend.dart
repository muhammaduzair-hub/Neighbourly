import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/events/data/event_repository.dart';
import '../../features/explore/data/help_repository.dart';
import '../../features/explore/data/service_repository.dart';
import '../../features/feed/data/feed_repository.dart';
import '../../features/messages/data/activity_repository.dart';
import '../../features/messages/data/chat_repository.dart';
import '../../features/orders/data/order_repository.dart';
import '../../features/profile/data/profile_repository.dart';
import 'photos.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Connects to Supabase and fills in the repositories. Tests set fakes instead.
Future<void> initBackend() async {
  if (_url.isEmpty || _key.isEmpty) {
    throw StateError(
      'Supabase is not configured. '
      'Run with --dart-define-from-file=env/dev.json (see README.md).',
    );
  }
  await Supabase.initialize(url: _url, publishableKey: _key);
  final db = Supabase.instance.client;
  auth = AuthRepository(
    db.auth,
    GoTrueClient(
      url: '$_url/auth/v1',
      headers: {'apikey': _key},
      autoRefreshToken: false,
      flowType: AuthFlowType.implicit,
    ),
  );
  profiles = ProfileRepository(db);
  feed = FeedRepository(db);
  photos = PhotoRepository(db);
  helpData = HelpRepository(db);
  serviceData = ServiceRepository(db);
  orderData = OrderRepository(db);
  eventData = EventRepository(db);
  chatData = ChatRepository(db);
  activityData = ActivityRepository(db);
}
