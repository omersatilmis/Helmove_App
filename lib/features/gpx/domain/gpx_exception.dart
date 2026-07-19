/// GPX okuma hatalarının tipi. Her biri kullanıcıya gösterilebilir bir
/// Türkçe mesaja karşılık gelir — UI'da `e.message` doğrudan basılabilir.
enum GpxErrorType {
  emptyFile,
  notXml,
  notGpx,
  noCoordinates,
  tooFewPoints,
  invalidCoordinates,
  tooLarge,
}

class GpxException implements Exception {
  final GpxErrorType type;

  const GpxException(this.type);

  String get message {
    switch (type) {
      case GpxErrorType.emptyFile:
        return 'Dosya boş.';
      case GpxErrorType.notXml:
        return 'Dosya geçerli bir GPX (XML) dosyası değil.';
      case GpxErrorType.notGpx:
        return 'Bu dosya bir GPX rotası içermiyor.';
      case GpxErrorType.noCoordinates:
        return 'GPX içinde konum noktası bulunamadı.';
      case GpxErrorType.tooFewPoints:
        return 'Rota çizmek için en az 2 nokta gerekli.';
      case GpxErrorType.invalidCoordinates:
        return 'Dosyadaki koordinatlar geçersiz.';
      case GpxErrorType.tooLarge:
        return 'Dosya çok büyük (en fazla 20 MB).';
    }
  }

  @override
  String toString() => 'GpxException(${type.name}): $message';
}
