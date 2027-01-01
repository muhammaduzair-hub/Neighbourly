import '../../core/state/live_list.dart';
import 'data/order_repository.dart';

final orderStore = OrderStore();

/// Orders I made and orders I got, newest first.
class OrderStore extends LiveList<ServiceOrder> {
  @override
  Future<List<ServiceOrder>> fetch() => orderData.mine();

  @override
  Stream<void> changes() => orderData.changes();

  ServiceOrder? byId(String id) => items.where((o) => o.id == id).firstOrNull;

  /// The ones I got as a provider, or the ones I made.
  List<ServiceOrder> list({required bool selling}) => [
    for (final o in items)
      if (o.selling == selling) o,
  ];

  int openCount({required bool selling}) =>
      list(selling: selling).where((o) => o.status.open).length;
}
