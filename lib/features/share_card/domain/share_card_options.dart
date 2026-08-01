/// Paylaşım kartının görsel stili.
enum ShareCardStyle {
  /// **Şeffaf sticker (varsayılan).** Arka plan yok: yalnızca iz + statlar +
  /// HELMOVE. Kullanıcı Instagram story'sinde kendi fotoğrafını/videosunu
  /// koyar, bunu üzerine sticker olarak bindirir.
  transparent,

  /// Koyu marka zemini (gradient + halo) — tek başına duran kart.
  brand,

  /// Kullanıcının fotoğrafı arka plan + koyu overlay.
  photo,
}

extension ShareCardStyleX on ShareCardStyle {
  bool get isTransparent => this == ShareCardStyle.transparent;

  /// Zeminli stillerde Story/Gönderi oranı seçilebilir; şeffaf sticker
  /// içeriğine göre kırpılır, oran kavramı yoktur.
  bool get supportsFormat => this != ShareCardStyle.transparent;
}

/// Zeminli kartın çıktı oranı. Ölçüler Instagram'ın önerdiği piksel
/// boyutlarıdır ve kart bu **logical** boyutta layout edilir
/// (capture pixelRatio = 1 → birebir).
enum ShareCardFormat {
  /// Story / Reels: 9:16.
  story(1080, 1920),

  /// Feed gönderisi: 4:5 — akışta en çok yer kaplayan oran (1:1'den büyük).
  post(1080, 1350);

  const ShareCardFormat(this.width, this.height);

  final double width;
  final double height;

  double get aspectRatio => width / height;
}
