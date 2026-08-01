import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/core/constants/report_enums.dart';
import 'package:helmove/features/help/data/models/report_dto.dart';

/// Backend sözleşmesi (`CreateReportDto` / `ReportDto`, Swagger örneği):
/// istekte enum'lar metin, `targetId` int; yanıtta da enum'lar metin gelir.
/// Mobil taraf eskiden int gönderdiği için sunucu isteği hiç bağlayamıyordu
/// ("The JSON value could not be converted to System.String").
void main() {
  group('ReportDto.toJson', () {
    test('enum alanlarını backend metinleri olarak gönderir', () {
      final dto = ReportDto(
        targetId: '42',
        targetType: ReportTargetType.content.value,
        category: ReportCategory.spam.value,
        description: 'Spam içerik',
        status: ReportStatus.pending.value,
      );

      expect(dto.toJson(), {
        'targetType': 'Content',
        'targetId': 42,
        'category': 'Spam',
        'description': 'Spam içerik',
      });
    });

    test('çok kelimeli enum adları PascalCase üretir', () {
      final dto = ReportDto(
        targetId: '7',
        targetType: ReportTargetType.groupRide.value,
        category: ReportCategory.inappropriateContent.value,
        description: 'x',
        status: ReportStatus.pending.value,
      );

      final json = dto.toJson();
      expect(json['targetType'], 'GroupRide');
      expect(json['category'], 'InappropriateContent');
    });

    test('sunucu tarafı alanlarını isteğe koymaz', () {
      final dto = ReportDto(
        id: 9,
        reporterId: '3',
        targetId: '1',
        targetType: ReportTargetType.user.value,
        category: ReportCategory.other.value,
        description: 'x',
        status: ReportStatus.resolved.value,
      );

      expect(dto.toJson().keys, isNot(contains('id')));
      expect(dto.toJson().keys, isNot(contains('status')));
      expect(dto.toJson().keys, isNot(contains('reporterId')));
    });
  });

  group('ReportDto.fromJson', () {
    test('sunucunun metin enum ve int id yanıtını çözer', () {
      final dto = ReportDto.fromJson({
        'id': 12,
        'reporterId': 5,
        'targetType': 'GroupRide',
        'targetId': 88,
        'category': 'HateSpeech',
        'description': 'Nefret söylemi',
        'status': 'UnderReview',
        'createdAt': '2026-07-31T16:00:00Z',
        'reviewedAt': '2026-07-31T17:00:00Z',
      });

      expect(dto.id, 12);
      expect(dto.reporterId, '5');
      expect(dto.targetId, '88');
      expect(dto.targetType, ReportTargetType.groupRide.value);
      expect(dto.category, ReportCategory.hateSpeech.value);
      expect(dto.status, ReportStatus.underReview.value);
      expect(dto.updatedAt, isNotNull);
    });

    test('tanınmayan/eksik alanlarda çökmez', () {
      final dto = ReportDto.fromJson({
        'targetType': 'Bilinmeyen',
        'targetId': 3,
        'category': null,
        'status': 'YokBöyleDurum',
      });

      expect(dto.targetType, ReportTargetType.content.value);
      expect(dto.category, ReportCategory.other.value);
      expect(dto.status, ReportStatus.pending.value);
      expect(dto.description, '');
    });

    test('eski int biçimini de kabul eder', () {
      final dto = ReportDto.fromJson({
        'targetType': 0,
        'targetId': 1,
        'category': 1,
        'status': 2,
        'description': 'x',
      });

      expect(dto.targetType, ReportTargetType.user.value);
      expect(dto.category, ReportCategory.harassment.value);
      expect(dto.status, ReportStatus.resolved.value);
    });
  });
}
