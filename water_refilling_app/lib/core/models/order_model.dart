import 'container_model.dart';

enum OrderSource { route, unscheduled, newCustomer, manual, customerPortal }

extension OrderSourceExt on OrderSource {
  String get label {
    switch (this) {
      case OrderSource.route:
        return 'Scheduled Route';
      case OrderSource.unscheduled:
        return 'Unscheduled Pickup';
      case OrderSource.newCustomer:
        return 'New Customer';
      case OrderSource.manual:
        return 'Manual Order';
      case OrderSource.customerPortal:
        return 'Customer Portal';
    }
  }

  static OrderSource fromString(String s) {
    switch (s) {
      case 'route':
        return OrderSource.route;
      case 'unscheduled':
        return OrderSource.unscheduled;
      case 'newCustomer':
        return OrderSource.newCustomer;
      case 'customerPortal':
        return OrderSource.customerPortal;
      default:
        return OrderSource.manual;
    }
  }
}

enum OrderStatus { pending, inTransit, delivered }

enum PaymentStatus { paid, pending }

extension OrderStatusExt on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.inTransit:
        return 'Picked Up';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  static OrderStatus fromString(String s) {
    switch (s) {
      case 'pickup':    // legacy DB value
      case 'inTransit':
        return OrderStatus.inTransit;
      case 'delivered':
        return OrderStatus.delivered;
      default:
        return OrderStatus.pending;
    }
  }
}

extension PaymentStatusExt on PaymentStatus {
  String get label => this == PaymentStatus.paid ? 'Paid' : 'Unpaid';

  static PaymentStatus fromString(String s) =>
      s == 'paid' ? PaymentStatus.paid : PaymentStatus.pending;
}

class OrderModel {
  final int? id;
  final int customerId;
  final int? riderId;
  final int? routeId;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final ContainerType containerType;
  final DateTime date;
  final DateTime createdAt;
  final bool isUnscheduled;
  final int quantity;
  final double unitPrice;
  final OrderSource source;

  OrderModel({
    this.id,
    required this.customerId,
    this.riderId,
    this.routeId,
    this.status = OrderStatus.pending,
    this.paymentStatus = PaymentStatus.pending,
    required this.containerType,
    DateTime? date,
    DateTime? createdAt,
    this.isUnscheduled = false,
    this.quantity = 1,
    this.unitPrice = 25.0,
    this.source = OrderSource.manual,
  })  : date = date ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  double get amount => quantity * unitPrice;

  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_id': customerId,
        'rider_id': riderId,
        'route_id': routeId,
        'status': status.name,
        'payment_status': paymentStatus.name,
        'container_type': containerType.name,
        'date': date.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'is_biglaang': isUnscheduled ? 1 : 0,
        'quantity': quantity,
        'unit_price': unitPrice,
        'source': source.name,
      };

  factory OrderModel.fromMap(Map<String, dynamic> map) => OrderModel(
        id: map['id'],
        customerId: map['customer_id'],
        riderId: map['rider_id'],
        routeId: map['route_id'],
        status: OrderStatusExt.fromString(map['status']),
        paymentStatus: PaymentStatusExt.fromString(map['payment_status']),
        containerType: ContainerTypeExt.fromString(map['container_type']),
        date: DateTime.parse(map['date']),
        createdAt: map['created_at'] != null
            ? DateTime.parse(map['created_at'] as String)
            : DateTime.parse(map['date']),
        isUnscheduled: map['is_biglaang'] == 1,
        quantity: (map['quantity'] as int?) ?? 1,
        unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 25.0,
        source: OrderSourceExt.fromString(map['source'] as String? ?? 'manual'),
      );

  OrderModel copyWith({
    int? id,
    int? customerId,
    int? riderId,
    int? routeId,
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    ContainerType? containerType,
    DateTime? date,
    DateTime? createdAt,
    bool? isUnscheduled,
    int? quantity,
    double? unitPrice,
    OrderSource? source,
  }) =>
      OrderModel(
        id: id ?? this.id,
        customerId: customerId ?? this.customerId,
        riderId: riderId ?? this.riderId,
        routeId: routeId ?? this.routeId,
        status: status ?? this.status,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        containerType: containerType ?? this.containerType,
        date: date ?? this.date,
        createdAt: createdAt ?? this.createdAt,
        isUnscheduled: isUnscheduled ?? this.isUnscheduled,
        quantity: quantity ?? this.quantity,
        unitPrice: unitPrice ?? this.unitPrice,
        source: source ?? this.source,
      );
}
