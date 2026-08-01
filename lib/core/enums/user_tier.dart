/// Abonelik seviyesi.
///
/// Pro kaldırıldı (RevenueCat ve App Store'dan da silindi); Plus tek ücretli
/// seviyedir. Veritabanında kalmış eski bir `Pro`/`2` değeri gelirse
/// [fromString] ve [fromIndex] bunu **Plus**'a eşler — ücretli bir kullanıcıyı
/// Free'ye düşürmek, ona en üst mevcut seviyeyi vermekten daha kötüdür.
enum UserTier {
  free('Free', 0),
  plus('Plus', 1);

  final String name;
  final int level;
  const UserTier(this.name, this.level);

  int get tierIndex => level;

  static UserTier fromString(String? value) {
    if (value == null) return UserTier.free;
    final normalized = value.toLowerCase();
    // Kaldırılan Pro seviyesi — eski kayıtlar Plus sayılır.
    if (normalized == 'pro') return UserTier.plus;
    return UserTier.values.firstWhere(
      (e) => e.name.toLowerCase() == normalized,
      orElse: () => UserTier.free,
    );
  }

  /// 1 ve üzeri Plus'tır; 2 (eski Pro) dahil.
  static UserTier fromIndex(int? value) =>
      (value ?? 0) >= 1 ? UserTier.plus : UserTier.free;

  static UserTier fromJson({String? tier, int? tierIndex}) {
    if (tierIndex != null) return UserTier.fromIndex(tierIndex);
    return UserTier.fromString(tier);
  }

  /// Checks if the current tier meets or exceeds the [required] tierIndex.
  bool hasTierIndex(int requiredTierIndex) => tierIndex >= requiredTierIndex;

  /// Checks if the current tier meets or exceeds the [required] tierIndex.
  bool meets(UserTier required) => hasTierIndex(required.tierIndex);

  bool get isPremium => hasTierIndex(1);
  bool get isPlus => hasTierIndex(1);
}
