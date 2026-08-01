import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/features/group_ride/data/models/group_ride_message_model.dart';

/// Aynı model hem `GET /api/GroupRide/{id}/messages` yanıtından hem SignalR
/// `ReceiveGroupRideMessage` olayından besleniyor; ikisi de backend'deki
/// `GroupRideMessageDto`'nun camelCase serileştirmesi. Bu yüzden parse tek
/// noktada ve burada sözleşmeye karşı doğrulanıyor.
void main() {
  group('GroupRideMessageModel.tryParse', () {
    test('sunucu yanıtını çözer', () {
      final model = GroupRideMessageModel.tryParse({
        'id': 12,
        'groupRideId': 5,
        'senderId': 2,
        'senderUsername': 'emre1087',
        'senderProfilePictureUrl': '/uploads/profiles/2.jpg',
        'content': 'Cumartesi 09:00 buluşalım',
        'sentAt': '2026-08-01T06:30:00Z',
        'isSystemMessage': false,
      });

      expect(model, isNotNull);
      expect(model!.id, 12);
      expect(model.groupRideId, 5);
      expect(model.senderId, 2);
      expect(model.senderUsername, 'emre1087');
      expect(model.content, 'Cumartesi 09:00 buluşalım');
      expect(model.isSystemMessage, isFalse);
      // Sunucu UTC gönderiyor, arayüz yerel saat gösteriyor.
      expect(model.sentAt.isUtc, isFalse);
    });

    test('id yoksa null döner — bozuk kayıt listeye sızmaz', () {
      expect(GroupRideMessageModel.tryParse({'content': 'x'}), isNull);
    });

    test('opsiyonel alanlar eksikken çökmez', () {
      final model = GroupRideMessageModel.tryParse({'id': 3});

      expect(model, isNotNull);
      expect(model!.content, '');
      expect(model.senderUsername, '');
      expect(model.senderProfilePictureUrl, isNull);
      expect(model.isSystemMessage, isFalse);
    });

    test('boş avatar url null sayılır', () {
      final model = GroupRideMessageModel.tryParse({
        'id': 4,
        'senderProfilePictureUrl': '   ',
      });

      expect(model!.senderProfilePictureUrl, isNull);
    });

    test('sistem mesajı işaretlenir', () {
      final model = GroupRideMessageModel.tryParse({
        'id': 7,
        'content': 'Ali gruba katıldı',
        'isSystemMessage': true,
      });

      expect(model!.isSystemMessage, isTrue);
    });

    test('eşitlik id üzerinden — çift yayın tekilleştirilebilsin', () {
      // Mesaj hem POST yanıtından hem SignalR'dan gelebiliyor.
      final fromRest = GroupRideMessageModel.tryParse({'id': 9, 'content': 'a'});
      final fromSocket = GroupRideMessageModel.tryParse({
        'id': 9,
        'content': 'a',
      });

      expect(fromRest, equals(fromSocket));
      expect({fromRest, fromSocket}.length, 1);
    });
  });
}
