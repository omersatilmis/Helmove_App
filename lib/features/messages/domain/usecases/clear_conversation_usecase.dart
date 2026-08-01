import '../repositories/message_repository.dart';

/// Sohbeti yalnızca oturum sahibinin görünümünden temizler (clear-for-me).
///
/// [DeleteConversationUseCase]'den farkı: karşı taraf hiçbir değişiklik görmez.
/// Backend mesajı silmez, yalnızca `DeletedForSender`/`DeletedForReceiver`
/// bayrağını işaretler; iki taraf da temizlediğinde kayıt fiziksel olarak
/// silinir (bkz. `MessageService.ClearConversationAsync`).
class ClearConversationUseCase {
  final MessageRepository repository;

  ClearConversationUseCase(this.repository);

  Future<void> call(int otherUserId) async {
    return await repository.clearConversation(otherUserId);
  }
}
