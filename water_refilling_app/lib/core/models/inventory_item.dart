class InventoryItem {
  final int? id;
  final String type;
  int stock;
  final int restockThreshold;
  final DateTime? lastRestocked;

  InventoryItem({
    this.id,
    required this.type,
    required this.stock,
    required this.restockThreshold,
    this.lastRestocked,
  });

  String get label {
    switch (type) {
      case 'safetySeal':
        return 'Safety Seal';
      case 'waterFilter':
        return 'Water Filter';
      default:
        return type;
    }
  }

  bool get needsRestock => stock <= restockThreshold;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'stock': stock,
        'restock_threshold': restockThreshold,
        'last_restocked': lastRestocked?.toIso8601String(),
      };

  factory InventoryItem.fromMap(Map<String, dynamic> map) => InventoryItem(
        id: map['id'],
        type: map['type'],
        stock: map['stock'],
        restockThreshold: map['restock_threshold'],
        lastRestocked: map['last_restocked'] != null
            ? DateTime.parse(map['last_restocked'])
            : null,
      );

  InventoryItem copyWith({
    int? id,
    String? type,
    int? stock,
    int? restockThreshold,
    DateTime? lastRestocked,
  }) =>
      InventoryItem(
        id: id ?? this.id,
        type: type ?? this.type,
        stock: stock ?? this.stock,
        restockThreshold: restockThreshold ?? this.restockThreshold,
        lastRestocked: lastRestocked ?? this.lastRestocked,
      );
}
