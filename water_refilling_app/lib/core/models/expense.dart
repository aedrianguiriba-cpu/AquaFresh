enum ExpenseCategory { gas, maintenance, electricity, wages, materials }

extension ExpenseCategoryExt on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.gas:
        return 'Gas';
      case ExpenseCategory.maintenance:
        return 'Maintenance';
      case ExpenseCategory.electricity:
        return 'Electricity';
      case ExpenseCategory.wages:
        return 'Rider Wages';
      case ExpenseCategory.materials:
        return 'Materials';
    }
  }

  static ExpenseCategory fromString(String s) {
    switch (s) {
      case 'gas':
        return ExpenseCategory.gas;
      case 'maintenance':
        return ExpenseCategory.maintenance;
      case 'electricity':
        return ExpenseCategory.electricity;
      case 'wages':
        return ExpenseCategory.wages;
      case 'materials':
        return ExpenseCategory.materials;
      // legacy category mappings
      case 'riderExpense':
        return ExpenseCategory.gas;
      case 'overhead':
        return ExpenseCategory.electricity;
      case 'inventory':
      case 'onboarding':
        return ExpenseCategory.materials;
      case 'payroll':
        return ExpenseCategory.wages;
      default:
        return ExpenseCategory.materials;
    }
  }
}

class Expense {
  final int? id;
  final String description;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;

  Expense({
    this.id,
    required this.description,
    required this.amount,
    required this.category,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'description': description,
        'amount': amount,
        'category': category.name,
        'date': date.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'],
        description: map['description'],
        amount: (map['amount'] as num).toDouble(),
        category: ExpenseCategoryExt.fromString(map['category']),
        date: DateTime.parse(map['date']),
      );
}
