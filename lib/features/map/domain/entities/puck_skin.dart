/// Haritada kullanıcının konumunu gösteren motor puck'ının bir varyantı.
///
/// Katalog backend'den gelir (`GET /api/puck-skins`); görseller uygulama
/// paketine gömülmez, indirilip cache'lenir.
class PuckSkin {
  final String key;
  final String name;
  final String? description;

  /// Aynı motorun renk varyantlarını tek kartta toplayan grup kimliği
  /// (örn. "classic"). Null ise seçim ekranında tek başına görünür.
  final String? groupKey;

  /// Grup kartında gösterilecek ad (örn. "Klasik").
  final String? groupName;

  /// Renk şeridindeki noktanın rengi ("#RRGGBB"). Yalnızca gruplu skinlerde dolu.
  final String? colorHex;

  /// Haritaya basılan görsel — şeffaf PNG, kuzeye (yukarı) bakar.
  final String imageUrl;

  /// Seçim listesindeki önizleme. Backend boş bırakırsa [imageUrl] ile aynı gelir.
  final String previewImageUrl;

  /// Varsa 3D model (GLB) URL'i. Bugün kullanılmıyor; 3D puck'a geçildiğinde
  /// mobil bu alanı okuyup model layer'a bağlayacak.
  final String? modelUrl;
  final double? modelScale;

  final bool isPremium;
  final bool isDefault;

  /// Kullanıcının tier'ı bu skini seçmeye yetiyor mu.
  final bool isUnlocked;

  final bool isSelected;

  const PuckSkin({
    required this.key,
    required this.name,
    required this.imageUrl,
    required this.previewImageUrl,
    this.description,
    this.groupKey,
    this.groupName,
    this.colorHex,
    this.modelUrl,
    this.modelScale,
    this.isPremium = false,
    this.isDefault = false,
    this.isUnlocked = true,
    this.isSelected = false,
  });

  /// 3D modeli olan varyantlar seçim ekranında "3D" rozetiyle işaretlenir.
  bool get has3DModel => modelUrl != null && modelUrl!.isNotEmpty;

  PuckSkin copyWith({bool? isSelected}) => PuckSkin(
    key: key,
    name: name,
    description: description,
    groupKey: groupKey,
    groupName: groupName,
    colorHex: colorHex,
    imageUrl: imageUrl,
    previewImageUrl: previewImageUrl,
    modelUrl: modelUrl,
    modelScale: modelScale,
    isPremium: isPremium,
    isDefault: isDefault,
    isUnlocked: isUnlocked,
    isSelected: isSelected ?? this.isSelected,
  );
}

/// Seçim ekranındaki tek bir kart.
///
/// Gruplu skinler ([PuckSkin.groupKey] dolu olanlar) tek kartta toplanır ve
/// kart seçilince altta renk şeridi açılır; grupsuz skinler tek varyantlı
/// kart olarak temsil edilir.
class PuckSkinCard {
  /// Gruplu kartlarda grup kimliği, tekil kartlarda skinin kendi key'i.
  final String id;
  final String title;
  final List<PuckSkin> variants;

  const PuckSkinCard({
    required this.id,
    required this.title,
    required this.variants,
  });

  bool get isGroup => variants.length > 1;

  /// Kartın kapak görselini ve rozetlerini belirleyen varyant: kullanıcının
  /// seçtiği renk, yoksa gruptaki ilk varyant.
  PuckSkin representative(String? selectedKey) {
    for (final v in variants) {
      if (v.key == selectedKey) return v;
    }
    return variants.first;
  }

  bool containsKey(String? key) => variants.any((v) => v.key == key);

  /// Gruptaki tüm varyantlar premium ise kart kilitli sayılır; en az biri
  /// ücretsizse kart açıktır, kilit tek tek renklerde gösterilir.
  bool get isFullyLocked => variants.every((v) => !v.isUnlocked);

  /// Kataloğu kartlara böler. Grup sırası, gruptaki ilk skinin sırasını korur.
  static List<PuckSkinCard> fromSkins(List<PuckSkin> skins) {
    final cards = <PuckSkinCard>[];
    final groupIndex = <String, int>{};

    for (final skin in skins) {
      final group = skin.groupKey;

      if (group == null || group.isEmpty) {
        cards.add(PuckSkinCard(id: skin.key, title: skin.name, variants: [skin]));
        continue;
      }

      final existing = groupIndex[group];
      if (existing == null) {
        groupIndex[group] = cards.length;
        cards.add(PuckSkinCard(
          id: group,
          title: skin.groupName?.isNotEmpty == true ? skin.groupName! : skin.name,
          variants: [skin],
        ));
      } else {
        cards[existing].variants.add(skin);
      }
    }

    return cards;
  }
}

/// Puck kataloğu ve kullanıcının mevcut seçimi.
class PuckSkinCatalog {
  final List<PuckSkin> skins;

  /// Kullanıcı seçim yapmadıysa varsayılan skinin key'i gelir.
  final String? selectedKey;

  const PuckSkinCatalog({this.skins = const [], this.selectedKey});

  PuckSkin? get selected {
    for (final skin in skins) {
      if (skin.key == selectedKey) return skin;
    }
    return skins.isEmpty ? null : skins.first;
  }
}
