import 'wage_period.dart';

class Cleaner {
  final int? id;
  final String name;
  final double wage;
  final WagePeriod wagePeriod;
  final DateTime? lastPaidAt;

  Cleaner({
    this.id,
    required this.name,
    required this.wage,
    this.wagePeriod = WagePeriod.weekly,
    this.lastPaidAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'wage': wage,
        'wage_period': wagePeriod.name,
        'last_paid_at': lastPaidAt?.toIso8601String(),
      };

  factory Cleaner.fromMap(Map<String, dynamic> map) => Cleaner(
        id: map['id'],
        name: map['name'],
        wage: (map['wage'] as num).toDouble(),
        wagePeriod: WagePeriodX.fromName(map['wage_period'] as String?),
        lastPaidAt: map['last_paid_at'] != null
            ? DateTime.parse(map['last_paid_at'] as String)
            : null,
      );

  Cleaner copyWith({
    int? id,
    String? name,
    double? wage,
    WagePeriod? wagePeriod,
    DateTime? lastPaidAt,
  }) =>
      Cleaner(
        id: id ?? this.id,
        name: name ?? this.name,
        wage: wage ?? this.wage,
        wagePeriod: wagePeriod ?? this.wagePeriod,
        lastPaidAt: lastPaidAt ?? this.lastPaidAt,
      );
}
