import 'container_model.dart';
import 'customer.dart';
import 'order_model.dart';
import 'route_model.dart';

enum ScheduleType { delivery, pickup, both }

class ScheduleEntry {
  final RouteModel route;
  final Customer customer;
  final List<OrderModel> orders;
  final ScheduleType scheduleType;
  final List<ContainerType> containerTypes;

  const ScheduleEntry({
    required this.route,
    required this.customer,
    required this.orders,
    this.scheduleType = ScheduleType.delivery,
    this.containerTypes = const [],
  });

  bool get hasMissingOrders {
    if (containerTypes.isEmpty) return orders.isEmpty;
    final activeTypes = orders.map((o) => o.containerType).toSet();
    return containerTypes.any((t) => !activeTypes.contains(t));
  }
}
