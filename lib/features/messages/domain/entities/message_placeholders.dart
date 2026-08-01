/// Altyazısız bir fotoğraf mesajı gönderilirken `content` alanına yazılan
/// yer tutucu.
///
/// ÇEVRİLMEZ: bu metin backend'e kaydediliyor ve sohbet balonunda
/// "altyazı yok" kararı buna eşitlik kontrolüyle veriliyor. Dile göre
/// değişseydi, başka bir dilde gönderilmiş eski mesajlarda karşılaştırma
/// tutmaz ve yer tutucu balonda ham metin olarak görünürdü.
///
/// Kalıcı çözüm backend tarafında: altyazısızlığı `content` metniyle değil
/// ayrı bir alanla (ör. `hasCaption`) taşımak. O gelene kadar sabit burada
/// tek noktadan yönetilir.
const String kPhotoMessagePlaceholder = '📷 Fotoğraf';

/// Sesli mesaj gönderilirken `content` alanına yazılan yer tutucu.
/// [kPhotoMessagePlaceholder] ile aynı gerekçeyle ÇEVRİLMEZ.
const String kVoiceMessagePlaceholder = '🎤 Sesli mesaj';
