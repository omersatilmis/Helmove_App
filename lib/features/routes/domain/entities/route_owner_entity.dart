/// Paylaşılan rotanın sahibi + sürücü istatistikleri.
class RouteOwnerEntity {
  final int id;
  final String displayName;
  final String? avatarUrl;
  final RiderStats? riderStats;

  const RouteOwnerEntity({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.riderStats,
  });
}

/// Backend aggregate — rota sahibinin toplam sürücü istatistikleri.
class RiderStats {
  final int totalSharedRoutes;
  final int totalRides;
  final double totalDistanceKm;

  const RiderStats({
    required this.totalSharedRoutes,
    required this.totalRides,
    required this.totalDistanceKm,
  });

  String get summaryLabel {
    final km = totalDistanceKm >= 10
        ? totalDistanceKm.toStringAsFixed(0)
        : totalDistanceKm.toStringAsFixed(1);
    return '$totalSharedRoutes rota · $totalRides sürüş · $km km';
  }
}
