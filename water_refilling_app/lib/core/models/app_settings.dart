import 'container_model.dart';

class AppSettings {
  final Map<ContainerType, double> prices;
  final Map<ContainerType, double> newGallonPrices;
  final Map<ContainerType, int> minQuantities;

  AppSettings({
    required this.prices,
    required this.newGallonPrices,
    required this.minQuantities,
  });

  double priceFor(ContainerType type) => prices[type] ?? 25.0;
  double newGallonPriceFor(ContainerType type) => newGallonPrices[type] ?? 300.0;
  int minQtyFor(ContainerType type) => minQuantities[type] ?? 1;

  AppSettings copyWithPrice(ContainerType type, double price) => AppSettings(
        prices: {...prices, type: price},
        newGallonPrices: newGallonPrices,
        minQuantities: minQuantities,
      );

  AppSettings copyWithNewGallonPrice(ContainerType type, double price) => AppSettings(
        prices: prices,
        newGallonPrices: {...newGallonPrices, type: price},
        minQuantities: minQuantities,
      );

  AppSettings copyWithMinQty(ContainerType type, int qty) => AppSettings(
        prices: prices,
        newGallonPrices: newGallonPrices,
        minQuantities: {...minQuantities, type: qty},
      );

  static AppSettings defaults() => AppSettings(
        prices: {
          ContainerType.bottle: 7.0,
          ContainerType.roundDispenser: 25.0,
          ContainerType.slimGallon: 25.0,
        },
        newGallonPrices: {
          ContainerType.bottle: 50.0,
          ContainerType.roundDispenser: 300.0,
          ContainerType.slimGallon: 280.0,
        },
        minQuantities: {
          ContainerType.bottle: 200,
          ContainerType.roundDispenser: 1,
          ContainerType.slimGallon: 1,
        },
      );
}
