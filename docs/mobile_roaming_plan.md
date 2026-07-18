# Mobil Plan — Gezinti Modu (Sosyal Gezinti / Roaming)

> Bu doküman mobil tarafın yol haritasıdır. Backend sözleşmesi ayrı dokümanda: **`docs/backend_roaming_spec.md`** — hub metod adları ve payload'lar oradan takip edilir, iki doküman birbiriyle senkron tutulmalıdır.
>
> Son güncelleme: 2026-07-02 — Faz 1 tamamlandı, güvenlik revizyonu (DM gating, block/report, home zone, verified rider, cold start) plana işlendi.

---

## 0. Vizyon ve Güvenlik İlkesi

Gezinti Modu, motorcuların yol üstünde sosyalleşmesi için opt-in bir presence katmanıdır: yakındaki sürücüleri haritada gör, selamlaş, buluş. Arkadaş edinme özelliği doğası gereği rahatsız edici kullanıcıları da çeker — **tasarımın temel taşı bu yüzden güvenliktir**:

- Rahatsız edici davranış → kadın kullanıcılar kaçar → platform tek cinsiyetli olur → herkes churn eder. **Güvenlik = retention stratejisi.**
- Bu yüzden değiştirilemez kurallar:
  1. **İlk temas yalnızca wave'dir** (hazır selam, serbest metin yok). DM/sesli arama/intercom daveti **mutual** olmadan (wave karşılıklı kabul VEYA arkadaşlık) AÇILMAZ — butonlar kilitli gösterilir.
  2. **Block/report, wave ile aynı fazda ship edilir** — ertelenemez.
  3. Konum gizliliği sunucu taraflıdır (grid-snap ~250 m); mobil koordinatı asla metin olarak göstermez, mesafeyi yuvarlar ("~800 m").
  4. Home zone (Faz 4): ev/iş çevresinde otomatik görünmezlik.
  5. Verified Rider rozeti (Faz 5): kayıtlı sürüş km'si olan gerçek sürücüyü sahte hesaptan ayırır.

---

## 1. Mimari (Faz 1'de kuruldu — MEVCUT)

### Kod haritası

```
lib/features/roaming/
  data/
    api/roaming_api.dart                    # REST: GET /api/roam/nearby, GET/PUT /api/roam/settings
    models/roam_settings_model.dart
    repositories/roaming_repository_impl.dart
  domain/
    entities/roam_settings.dart
    repositories/roaming_repository.dart
  presentation/
    controller/
      roaming_controller.dart               # ANA SINIF — ChangeNotifier, GetIt lazySingleton
      roam_rider.dart                       # immutable rider modeli
      adaptive_location_profile.dart        # hareket durumu makinesi (pil tasarrufu)
    map/roaming_map_layer.dart              # harita render helper (map_page'i şişirmez)
    widgets/
      roam_mode_panel.dart                  # harita üstü "Gezinti • N" paneli
      roam_start_dialog.dart                # ilk kullanım görünürlük onboarding'i

lib/core/services/models/roam_payloads.dart # SignalR payload'ları (RoamVisibility enum dahil)
```

### Değiştirilen mevcut dosyalar

| Dosya | Değişiklik |
|---|---|
| `lib/core/services/signalr_service.dart` | `StartRoaming/StopRoaming/UpdateRoamLocation` invoke + `RoamSnapshot/RoamRiderUpdated/RoamRiderLeft` broadcast stream'leri (callhub üzerinde, yeni hub yok) |
| `lib/features/map/presentation/pages/map_page.dart` | `_roaming` listener + `RoamingMapLayer.attach()` (`_initAnnotationManagers` içinde) + `RoamModePanel` overlay (live ride paneliyle çakışmaz) |
| `lib/core/widgets/quick_actions_bottom_sheet.dart` | İkinci seçenek "Gezinti Modu" / "Gezinti Modunu Kapat" + `_toggleRoaming` akışı (izin → onboarding → runtime → start → `/map`) |
| `lib/core/di/injection_container.dart` | `RoamingApi`, `RoamingRepository`, `RoamingController` lazySingleton kayıtları (initCore içinde, LiveRideController bloğunun ardından) |

### Kritik tasarım kararları

- **RoamingController = LiveRideController deseninin kopyala-uyarla hali.** Ortak baz sınıf ÇIKARILMADI (yaşam döngüleri farklı, erken soyutlama riski).
- **Adaptif GPS (pil):** >10 km/h → 10 sn'de bir gönderim (distanceFilter 30 m); 2-10 km/h → 15 sn; 2 dk sabit → GPS stream tamamen kapanır, 90 sn'de bir `getCurrentPosition(medium)` heartbeat (sunucu TTL yenilenir). Hareket algılanınca stream'e geri döner.
- **Tek GPS tüketicisi:** `RoamingController` constructor'da `LiveRideController`'ı dinler — grup sürüşü başlayınca `suspend()` (StopRoaming + GPS kapanır, mod açık kalır), sürüş bitince `resume()`. Grup sürüşü aktifken start edilirse askıda başlar. LiveRideController'a dokunulmadı (bağımlılık yönü: roaming → group_ride).
- **Reconnect:** SignalR `connectionStateStream` dinlenir; kopunca GPS durur, bağlanınca `StartRoaming` yeniden invoke edilir (sunucu presence connection-scoped) + REST `nearby` ile liste tazelenir.
- **Stale temizliği:** 30 sn'de bir, 2 dk'dan eski rider'lar haritadan düşürülür (sunucu TTL'ine çifte emniyet).
- **Görünürlük tercihi:** ilk kullanımda `roam_start_dialog` sorar (Herkes / Sadece Arkadaşlar + gizlilik açıklaması), SharedPreferences `roam.visibility` key'inde hatırlanır.
- **Marker:** `RiderMarkerFactory` reuse — gezinti ring rengi yeşil `0xFF00C853` (grup sürüşü mavi/amber'den ayrışır). Render deseni: güncelle-önce-oluştur, bitmap cache'li, serialize edilmiş render kuyruğu.

---

## 2. Fazlar

### ✅ Faz 1 — Presence çekirdeği + harita görünürlüğü (TAMAM, 2026-07-02)
Butona bas → yakındaki sürücüleri haritada gör. Backend hazır olunca uçtan uca test edilecek (bkz. §3 doğrulama).

### Faz 2 — Selamlaşma + güvenlik çekirdeği (SIRADAKİ)
**Block/report olmadan ship edilmez.**

Mobil işler:
- `roam_rider_card_sheet.dart` — marker tap → sürücü kartı: avatar, isim, moto/stil chip'leri, "~800 m", hız/yön, rozet. Aksiyonlar:
  - 👋 **Selamla** — her zaman açık (`SendRoamWave`), rate-limit hatası kullanıcıya nazikçe gösterilir.
  - **DM / Sesli ara / Intercom'a davet** — mutual olana kadar KİLİTLİ (kilit ikonu + "Selamlaş, kabul ederse yazışabilirsiniz"). Mutual olunca mevcut akışlara köprü: `/chat/:userId`, `SendCallRequest`, voice-session daveti.
  - Overflow menü: **Engelle** (`POST /api/roam/block/{id}`, onay dialog'u), **Bildir** (`POST /api/roam/report`, sebep seçimi).
- `roam_wave_toast.dart` — gelen selam üstten overlay (kabul / yoksay); `ReceiveRoamWave` + `RoamWaveAccepted` stream'leri SignalRService'e eklenir.
- Uygulama kapalıyken push → tap ile haritaya + kart açılır.
- Mutual durumu `RoamRider.isMutual` alanı olarak taşınır (snapshot/update payload'una backend ekler).

### Faz 3 — Anlık buluşma + etkinlikler + cold start
- `RoamMeetupsBloc` + meetup marker katmanı (bayrak ikonu + katılımcı sayısı badge) + `roam_meetup_create_sheet` (haritaya uzun bas veya panelden "+ Buluşma"; yer pin'i, başlık, saat — spontane hızlı seçenekler, max katılımcı) + `RoamMeetupDetailPage`.
- Planlı etkinlik yönetimi (yer/saat/katılımcı/duyuru) burada.
- **Cold start:** `GET /api/roam/spots` statik moto buluşma noktaları her zaman haritada — boş harita churn'üne karşı. Yoğunluk push'u backend işi.

### Faz 4 — Radar + filtreler + görünürlük tam seti + home zone
- Rider card'da mutual için "Radar'ı aç": `RoamRadarUpdate` (snap'siz konum + trail polyline).
- `roam_filter_bar.dart` — harita üstü chip'ler (moto tipi / stil), lokal + REST filtre.
- `RoamSettingsPage` — görünürlük segmented, ghost toggle, moto tipi/stil, **privacy zone tanımlama (harita üzerinden, maks 3)**, "geçmişi kaydet" toggle.
- Panelde ghost toggle'ı.

### Faz 5 — Geçmiş + rozet + Doğrulanmış Sürücü
- `RoamHistoryBloc` + `RoamHistoryPage` — oturum listesi → statik haritada karşılaşma noktaları + "kimlerle karşılaştım" avatar listesi → profil/DM.
- Profil sayfasına rozet widget'ı (`GET /api/roam/badge`).
- Rider card + marker'da **Verified Rider** rozeti / "yeni hesap" etiketi (`isVerifiedRider` alanı).

---

## 3. Doğrulama Senaryoları

- **Faz 1:** iki cihaz karşılıklı görünürlük ~10 sn; konum snap'li mi (koordinat karşılaştır); 2 dk sabit → log'da 90 sn heartbeat'e düşüş; app kill → karşı haritadan ~3 dk içinde silinme; grup sürüşü başlat → panel "Gezinti askıda" → sürüş bitince otomatik devam; SignalR reconnect → yeniden kayıt + REST snapshot; hücre sınırı geçişi → liste tazelenir.
- **Faz 2:** selam → toast; offline → push; rate-limit hatası; kabul → mutual → kilitler açılır; mutual değilken DM/call kilitli; block → karşılıklı görünmezlik; report → shadow-limit (backend log'undan doğrula).
- **Faz 3:** buluşma marker'ı <5 sn'de yakın cihazda; katıl → sayaç; expire → düşer; seed spots boş bölgede görünüyor.
- **Faz 4:** ghost → anında kaybolur ama görmeye devam; privacy zone içine girince otomatik görünmezlik, çıkınca dönüş; filtre çalışır; mutual olmayan radar isteği reddedilir.
- **Faz 5:** 500 m/60 sn → encounter; ghost taraf kaydedilmez; 200 km eşiği → Verified rozeti.

---

## 4. Açık Konular / İleri Fikirler

- Grup-bazlı görünürlük ("yalnızca kulüp üyelerim görsün") — kadın sürücü kulüpleriyle launch partnership için güçlü koz (Faz 4+).
- Arka planda uzun süreli roaming için Android foreground notification ("Gezinti modu açık") — `RideRecordingService`'in kalıbı referans (şu an roaming yalnızca uygulama açıkken güvenilir).
- Launch stratejisi: 1-2 şehir odaklı başlangıç (yoğunluk hissi), tüm ülkeye sonra.
- Wave kabulünün karşılaşma geçmişiyle bağlanması ("geçen hafta Şile yolunda selamlaştınız") — Faz 5 sosyal hafıza hook'u.
