import '../../../../core/constants/report_enums.dart';
import '../../domain/entities/report_entity.dart';

/// `POST /api/reports` sözleşmesi.
///
/// Backend `CreateReportDto` enum'ları **metin** (`"Spam"`, `"Content"`),
/// `targetId`'yi ise **int** bekler. Alanlar burada int olarak tutulur,
/// dönüşüm yalnızca JSON sınırında yapılır.
class ReportDto {
  final int? id;
  final String? reporterId;
  final String targetId;
  final int targetType;
  final int category;
  final String description;
  final int status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ReportDto({
    this.id,
    this.reporterId,
    required this.targetId,
    required this.targetType,
    required this.category,
    required this.description,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  factory ReportDto.fromJson(Map<String, dynamic> json) {
    return ReportDto(
      id: json['id'] as int?,
      // Sunucu int döndürür; entity string tuttuğu için normalize edilir.
      reporterId: json['reporterId']?.toString(),
      targetId: json['targetId']?.toString() ?? '',
      targetType: ReportTargetType.fromApi(json['targetType']).value,
      category: ReportCategory.fromApi(json['category']).value,
      description: (json['description'] ?? '') as String,
      status: ReportStatus.fromApi(json['status']).value,
      createdAt: _parseDate(json['createdAt']),
      // Sunucu inceleme zamanını `reviewedAt` olarak döndürür.
      updatedAt: _parseDate(json['reviewedAt'] ?? json['updatedAt']),
    );
  }

  /// Yalnızca backend'in kabul ettiği alanlar gönderilir; `id`/`status` gibi
  /// sunucu tarafı alanlar isteğe konmaz.
  Map<String, dynamic> toJson() {
    return {
      'targetType': ReportTargetType.fromValue(targetType).apiValue,
      'targetId': int.tryParse(targetId) ?? 0,
      'category': ReportCategory.fromValue(category).apiValue,
      'description': description,
    };
  }

  ReportEntity toEntity() {
    return ReportEntity(
      id: id,
      reporterId: reporterId,
      targetId: targetId,
      targetType: ReportTargetType.fromValue(targetType),
      category: ReportCategory.fromValue(category),
      description: description,
      status: ReportStatus.fromValue(status),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime? _parseDate(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}
