enum ContainerType { bottle, roundDispenser, slimGallon }

extension ContainerTypeExt on ContainerType {
  String get label {
    switch (this) {
      case ContainerType.bottle:
        return 'Bottle';
      case ContainerType.roundDispenser:
        return 'Round Dispenser';
      case ContainerType.slimGallon:
        return 'Slim Gallon';
    }
  }

  static ContainerType fromString(String s) {
    switch (s) {
      case 'roundDispenser':
        return ContainerType.roundDispenser;
      case 'slimGallon':
        return ContainerType.slimGallon;
      default:
        return ContainerType.bottle;
    }
  }
}

class ContainerModel {
  final int? id;
  final ContainerType type;
  final int customerId;

  ContainerModel({
    this.id,
    required this.type,
    required this.customerId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'customer_id': customerId,
      };

  factory ContainerModel.fromMap(Map<String, dynamic> map) => ContainerModel(
        id: map['id'],
        type: ContainerTypeExt.fromString(map['type']),
        customerId: map['customer_id'],
      );
}
