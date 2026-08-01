import 'package:flutter/material.dart';

/// Backend enum'ları JSON'da **metin** olarak taşınır ("Spam", "GroupRide"...).
/// Dart tarafındaki camelCase adı PascalCase'e çevirir.
String _toApiValue(String enumName) =>
    '${enumName[0].toUpperCase()}${enumName.substring(1)}';

/// Backend'den gelen metni (veya eski int'i) Dart enum'ına çevirirken kullanılır.
T _fromApi<T extends Enum>(
  List<T> values,
  Object? raw,
  T fallback,
  T Function(int) fromValue,
) {
  if (raw == null) return fallback;
  if (raw is int) return fromValue(raw);

  final text = raw.toString().trim();
  if (text.isEmpty) return fallback;

  final asInt = int.tryParse(text);
  if (asInt != null) return fromValue(asInt);

  final lower = text.toLowerCase();
  for (final value in values) {
    if (value.name.toLowerCase() == lower) return value;
  }
  return fallback;
}

/// Backend'deki 'ReportCategory' enum'ı ile tam uyumlu.
///
/// Ekran etiketi enum'da TUTULMAZ — aktif dile göre değişir; `ReportEnumsL10n`
/// extension'ı üzerinden alınır.
enum ReportCategory {
  spam(0, Icons.block, Colors.orange),
  harassment(1, Icons.gavel, Colors.red),
  inappropriateContent(2, Icons.visibility_off, Colors.deepOrange),
  fakeAccount(3, Icons.person_off, Colors.blueGrey),
  violence(4, Icons.warning, Colors.redAccent),
  hateSpeech(5, Icons.campaign, Colors.deepPurple),
  scam(6, Icons.account_balance_wallet, Colors.teal),
  copyrightViolation(7, Icons.copyright, Colors.brown),
  other(8, Icons.more_horiz, Colors.grey);

  final int value;
  final IconData icon;
  final Color color;

  const ReportCategory(this.value, this.icon, this.color);

  /// `POST /api/reports` gövdesinde gönderilen metin — backend
  /// `Enum.TryParse<ReportCategory>` ile çözer.
  String get apiValue => _toApiValue(name);

  static ReportCategory fromValue(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => ReportCategory.other);

  static ReportCategory fromApi(Object? raw) =>
      _fromApi(values, raw, ReportCategory.other, fromValue);
}

/// Backend'deki 'ReportStatus' enum'ı ile tam uyumlu
enum ReportStatus {
  pending(0, Icons.hourglass_empty, Colors.orange),
  underReview(1, Icons.search, Colors.blue),
  resolved(2, Icons.check_circle, Colors.green),
  rejected(3, Icons.cancel, Colors.red),
  actionTaken(4, Icons.settings_suggest, Colors.indigo);

  final int value;
  final IconData icon;
  final Color color;

  const ReportStatus(this.value, this.icon, this.color);

  String get apiValue => _toApiValue(name);

  static ReportStatus fromValue(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => ReportStatus.pending);

  static ReportStatus fromApi(Object? raw) =>
      _fromApi(values, raw, ReportStatus.pending, fromValue);
}

/// Raporun hangi hedefe yapıldığını belirler
enum ReportTargetType {
  user(0, Icons.person),
  content(1, Icons.article),
  comment(2, Icons.comment),
  groupRide(3, Icons.motorcycle),
  message(4, Icons.message);

  final int value;
  final IconData icon;

  const ReportTargetType(this.value, this.icon);

  String get apiValue => _toApiValue(name);

  static ReportTargetType fromValue(int value) =>
      values.firstWhere((e) => e.value == value, orElse: () => ReportTargetType.content);

  static ReportTargetType fromApi(Object? raw) =>
      _fromApi(values, raw, ReportTargetType.content, fromValue);
}
