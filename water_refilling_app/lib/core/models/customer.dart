class Customer {
  final int? id;
  final String name;
  final bool isNew;
  final DateTime createdAt;
  final int? routeId;
  final String? address;

  Customer({
    this.id,
    required this.name,
    this.isNew = true,
    DateTime? createdAt,
    this.routeId,
    this.address,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'is_new': isNew ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'route_id': routeId,
        'address': address,
      };

  factory Customer.fromMap(Map<String, dynamic> map) => Customer(
        id: map['id'],
        name: map['name'],
        isNew: map['is_new'] == 1,
        createdAt: DateTime.parse(map['created_at']),
        routeId: map['route_id'],
        address: map['address'],
      );

  Customer copyWith({
    int? id,
    String? name,
    bool? isNew,
    DateTime? createdAt,
    int? routeId,
    bool clearRoute = false,
    String? address,
  }) =>
      Customer(
        id: id ?? this.id,
        name: name ?? this.name,
        isNew: isNew ?? this.isNew,
        createdAt: createdAt ?? this.createdAt,
        routeId: clearRoute ? null : (routeId ?? this.routeId),
        address: address ?? this.address,
      );
}
