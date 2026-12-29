/// Mock POI business data isolated for use while
/// `AppFeatureFlags.showMapBusinesses` is under development.
class PoiBusinessMock {
  final String title;
  final String subtitle;
  final String distance;
  final String duration;
  final String type;
  final String rating;
  final String reviewCount;
  final String priceLevel;
  final bool isOpen;
  final String address;
  final String iconUrl;
  final String? imageUrl;

  const PoiBusinessMock(
    this.title,
    this.subtitle,
    this.distance, {
    String? duration,
    this.type = 'İşletme',
    this.rating = '4.6',
    this.reviewCount = '120',
    this.priceLevel = '',
    this.isOpen = true,
    this.address = 'Bilinmiyor',
    this.iconUrl = '',
    this.imageUrl,
  }) : duration = duration ?? distance;
}

List<PoiBusinessMock> mockPoiBusinessesForTab(int index) {
  switch (index) {
    case 0:
      return const [
        PoiBusinessMock(
          'Shell',
          '7/24 - 0.8 km',
          '0.8 km',
          duration: '2 dk',
          type: 'Istasyon',
          rating: '4.6',
          reviewCount: '120',
          priceLevel: r'$$',
          isOpen: true,
          address: 'Merkez',
          iconUrl: '',
          imageUrl: '',
        ),
        PoiBusinessMock(
          'BP',
          'Rota üzeri - 2.1 km',
          '2.1 km',
          duration: '4 dk',
        ),
        PoiBusinessMock(
          'Opet',
          'İstasyon - 3.5 km',
          '3.5 km',
          duration: '6 dk',
        ),
      ];
    case 1:
      return const [
        PoiBusinessMock(
          'Mola Noktası',
          'Manzara - 1.4 km',
          '1.4 km',
          duration: '3 dk',
        ),
        PoiBusinessMock('Kafe', 'Kahve + WC', '1.9 km', duration: '5 dk'),
        PoiBusinessMock('Park', 'Gölge alan', '2.6 km', duration: '7 dk'),
      ];
    case 2:
      return const [
        PoiBusinessMock(
          'Lastikçi',
          'Acil servis',
          '1.2 km',
          duration: '4 dk',
        ),
        PoiBusinessMock(
          'Servis A',
          'Bakım - 2.7 km',
          '2.7 km',
          duration: '6 dk',
        ),
        PoiBusinessMock(
          'Elektrik',
          'Akü takviyesi',
          '3.8 km',
          duration: '8 dk',
        ),
      ];
    default:
      return const [
        PoiBusinessMock(
          'Ekipman Dükkanı',
          'Kask / Eldiven',
          '4.5 km',
          duration: '9 dk',
        ),
        PoiBusinessMock(
          'Outdoor',
          'Mont / Yağmurluk',
          '6.2 km',
          duration: '12 dk',
        ),
      ];
  }
}
