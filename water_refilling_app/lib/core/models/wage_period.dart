enum WagePeriod { daily, weekly, monthly }

extension WagePeriodX on WagePeriod {
  String get label => switch (this) {
        WagePeriod.daily => 'Daily',
        WagePeriod.weekly => 'Weekly',
        WagePeriod.monthly => 'Monthly',
      };

  String get suffix => switch (this) {
        WagePeriod.daily => '/day',
        WagePeriod.weekly => '/week',
        WagePeriod.monthly => '/month',
      };

  static WagePeriod fromName(String? name) => WagePeriod.values
      .firstWhere((p) => p.name == name, orElse: () => WagePeriod.weekly);
}
