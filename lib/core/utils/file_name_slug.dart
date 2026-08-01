/// Dışa aktarma/paylaşım dosya adları için ortak yardımcılar.
///
/// Dosya adını ASCII'ye indirgemek zorunlu: Android SAF ve iOS AirDrop
/// bozuk/Türkçe karakterli isimlerde takılabiliyor.
library;

const _turkishToAscii = {
  'ç': 'c', 'Ç': 'C', 'ğ': 'g', 'Ğ': 'G', 'ı': 'i', 'İ': 'I',
  'ö': 'o', 'Ö': 'O', 'ş': 's', 'Ş': 'S', 'ü': 'u', 'Ü': 'U',
};

/// Serbest metni `helmove_<ascii_slug>` biçimine indirger (uzantı eklenmez).
String slugifyFileName(
  String raw, {
  String prefix = 'helmove',
  int maxLength = 40,
}) {
  var text = raw.trim();
  _turkishToAscii.forEach((from, to) => text = text.replaceAll(from, to));
  text = text.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  text = text.replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
  if (text.isEmpty) text = 'rota';
  if (text.length > maxLength) text = text.substring(0, maxLength);
  return '${prefix}_$text';
}

/// Dosya adına eklenen dakika hassasiyetli zaman damgası (`20260726_1435`).
String fileNameTimestamp([DateTime? now]) {
  final t = now ?? DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}_${two(t.hour)}${two(t.minute)}';
}
