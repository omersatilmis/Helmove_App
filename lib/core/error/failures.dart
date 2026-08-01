import 'package:equatable/equatable.dart';

import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/app_exceptions.dart';

/// Repository katmanının döndürdüğü hata.
///
/// [message] SUNUCUDAN gelen açıklamayı taşır ve boş olabilir. Kullanıcıya
/// gösterilecek metin `FailureL10n.userText` ile üretilir: sunucu bir şey
/// söylediyse o, söylemediyse [code]'un aktif dildeki karşılığı. Böylece data
/// katmanı hiçbir dile bağlı metin üretmez.
abstract class Failure extends Equatable {
  final String message;

  /// Hatanın sınıfı — çeviri bunun üzerinden yapılır.
  final AppErrorCode code;

  const Failure([this.message = '', this.code = AppErrorCode.unknown]);

  @override
  List<Object> get props => [message, code];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message, super.code = AppErrorCode.serverError]);

  /// Typed exception'dan üretir; kod ve sunucu metni korunur.
  factory ServerFailure.from(AppException e) =>
      ServerFailure(e.message, e.code);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message, super.code = AppErrorCode.unknown]);
}
