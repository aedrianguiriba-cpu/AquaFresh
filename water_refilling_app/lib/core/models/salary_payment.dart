import 'wage_period.dart';

enum EmployeeType { rider, cleaner }

class SalaryPayment {
  final int? id;
  final EmployeeType employeeType;
  final int employeeId;
  final String employeeName;
  final double amount;
  final WagePeriod wagePeriod;
  final DateTime paidAt;

  SalaryPayment({
    this.id,
    required this.employeeType,
    required this.employeeId,
    required this.employeeName,
    required this.amount,
    required this.wagePeriod,
    DateTime? paidAt,
  }) : paidAt = paidAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'employee_type': employeeType.name,
        'employee_id': employeeId,
        'employee_name': employeeName,
        'amount': amount,
        'wage_period': wagePeriod.name,
        'paid_at': paidAt.toIso8601String(),
      };

  factory SalaryPayment.fromMap(Map<String, dynamic> map) => SalaryPayment(
        id: map['id'],
        employeeType: EmployeeType.values
            .firstWhere((t) => t.name == map['employee_type']),
        employeeId: map['employee_id'],
        employeeName: map['employee_name'],
        amount: (map['amount'] as num).toDouble(),
        wagePeriod: WagePeriodX.fromName(map['wage_period'] as String?),
        paidAt: DateTime.parse(map['paid_at'] as String),
      );
}
