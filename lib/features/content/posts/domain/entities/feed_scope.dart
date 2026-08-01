/// Feed kapsam filtresi. Wire değerleri backend `?scope=` sözleşmesiyle birebir
/// ve **iki feed'de de aynı**: `GET /api/posts/feed` (anasayfa) ve
/// `GET /api/routes` + `/api/routes/nearby` (Rotalar sekmesi).
///
/// Ekran etiketi enum'da TUTULMAZ — aktif dile göre ve feed'e göre değişir
/// (`mine` = "Gönderilerim" / "Rotalarım"); `FeedScopeL10n` veya
/// `RoutesScopeL10n` extension'ı üzerinden alınır.
enum FeedScope {
  global('global'),
  country('country'),
  friends('friends'),
  mine('mine');

  final String wireValue;
  const FeedScope(this.wireValue);
}
