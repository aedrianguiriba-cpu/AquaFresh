class RouteModel {
  final int? id;
  final String name;
  final List<int> deliveryDays; // 1=Mon … 7=Sun
  final List<int> pickupDays;
  List<int> riderIds;

  RouteModel({
    this.id,
    required this.name,
    required this.deliveryDays,
    List<int>? pickupDays,
    this.riderIds = const [],
  }) : pickupDays = pickupDays ?? [];

  // Backward-compat alias used by provider & schedule view
  List<int> get days => deliveryDays;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'days': deliveryDays.join(','),
        'pickup_days': pickupDays.join(','),
      };

  factory RouteModel.fromMap(Map<String, dynamic> map) => RouteModel(
        id: map['id'],
        name: map['name'],
        deliveryDays: _parseDays(map['days']),
        pickupDays: _parseDays(map['pickup_days']),
      );

  static List<int> _parseDays(Object? raw) =>
      (raw as String? ?? '')
          .split(',')
          .where((s) => s.isNotEmpty)
          .map(int.parse)
          .toList();

  static const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get daysLabel =>
      deliveryDays.isEmpty ? '—' : deliveryDays.map((d) => dayLabels[d - 1]).join(', ');

  String get pickupDaysLabel =>
      pickupDays.isEmpty ? '—' : pickupDays.map((d) => dayLabels[d - 1]).join(', ');

  RouteModel copyWith({
    int? id,
    String? name,
    List<int>? deliveryDays,
    List<int>? pickupDays,
    List<int>? riderIds,
  }) =>
      RouteModel(
        id: id ?? this.id,
        name: name ?? this.name,
        deliveryDays: deliveryDays ?? this.deliveryDays,
        pickupDays: pickupDays ?? this.pickupDays,
        riderIds: riderIds ?? this.riderIds,
      );
}
