import 'package:equatable/equatable.dart';
import '../../data/models/audio_settings_model.dart';
import '../../data/models/network_settings_model.dart';

enum SettingsStatus { initial, loading, success, failure }

/// Başarılı işlem sonrası gösterilecek mesaj. Bloc'un [BuildContext]'i
/// olmadığı için metnin kendisi değil, kimliği taşınır; çeviri sayfada
/// (`settings_page.dart`) yapılır.
enum SettingsSuccessMessage { privacyUpdated, unitsUpdated, mapUpdated }

class SettingsState extends Equatable {
  final SettingsStatus status;
  final String? errorMessage;
  final SettingsSuccessMessage? successMessage;
  final AudioSettingsModel? audioSettings;
  final NetworkSettingsModel? networkSettings;

  const SettingsState({
    this.status = SettingsStatus.initial,
    this.errorMessage,
    this.successMessage,
    this.audioSettings,
    this.networkSettings,
  });

  SettingsState copyWith({
    SettingsStatus? status,
    String? errorMessage,
    SettingsSuccessMessage? successMessage,
    AudioSettingsModel? audioSettings,
    NetworkSettingsModel? networkSettings,
  }) {
    return SettingsState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      successMessage: successMessage ?? this.successMessage,
      audioSettings: audioSettings ?? this.audioSettings,
      networkSettings: networkSettings ?? this.networkSettings,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    successMessage,
    audioSettings,
    networkSettings,
  ];
}
