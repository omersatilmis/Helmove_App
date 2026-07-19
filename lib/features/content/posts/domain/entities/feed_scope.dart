/// Anasayfa post feed'i kapsam filtresi. Wire değerleri backend
/// `GET /api/posts/feed?scope=` sözleşmesiyle birebir.
enum FeedScope {
  global('global', 'Global'),
  country('country', 'Ülkem'),
  friends('friends', 'Arkadaşlar'),
  mine('mine', 'Gönderilerim');

  final String wireValue;
  final String label;
  const FeedScope(this.wireValue, this.label);
}
