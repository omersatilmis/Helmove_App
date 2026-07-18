# Backend Rehberi — Gezinti Modu (Sosyal Gezinti / Roaming)

> Hedef: Gezinti modunu açan kullanıcılar **yakınlarındaki diğer gezinti modundaki sürücüleri** haritada görsün. Konum **yaklaşık** paylaşılır (sunucu taraflı grid-snap, ~250 m) — gerçek koordinat asla başka kullanıcıya gitmez. Mod tamamen **opt-in**'dir.

Bu doküman backend ekibi içindir. **Mobil taraf (Faz 1) tamamen hazır** ve aşağıdaki sözleşmeye göre kodlanmıştır — hub metod adları, payload key'leri ve REST uçları birebir bu şekilde implemente edilmelidir. Faz 2-5 sözleşmeleri de ileride referans olması için sonda özetlenmiştir.

---

## 0. Mimari Özet

- **Yeni hub AÇILMAYACAK.** Tüm Roam* metod/event'leri mevcut **`callhub`** üzerine eklenir (mobil 3. bir WebSocket bağlantısı açmasın diye). Kod şişmesini önlemek için Hub'ı partial class yapın: `CallHub.Roam.cs` + asıl mantık `IRoamingService`'te.
- **Yakınlık = geohash grupları.** Precision **5** geohash (~4.9 km hücre) SignalR group anahtarıdır: `roam:geo:{geohash5}`.
  - Kullanıcı konum güncelleyince geohash5 hesaplanır. Hücre değiştiyse connection eski dinleme gruplarından çıkarılıp **yeni hücre + 8 komşu hücre** gruplarına (dinleyici olarak) eklenir.
  - Yayın ise **yalnızca kullanıcının kendi hücresinin grubuna** yapılır → herkes 3×3'lük pencereyi dinler, herkes bir kez yayınlar, çift teslim olmaz.
  - Hücre değişiminde kullanıcıya yeni pencerenin **tam snapshot'ı** (`RoamSnapshot`) gönderilir; eski hücre grubuna `RoamRiderLeft` yayılır.
- **Presence store:** tek instance'ta `ConcurrentDictionary<int userId, RoamPresence>`; scale-out'ta Redis (`GEOADD roam:presence` + SignalR backplane). Kayıt alanları: `UserId, ConnectionId, Lat, Lng, SnappedLat, SnappedLng, Heading, SpeedKmh, Visibility, IsGhost, MotoType, RidingStyle, LastSeenAt`.
- **TTL / temizlik:** Mobil, sabit durumda **90 saniyede bir heartbeat** (`UpdateRoamLocation`) atar. Sunucuda **150–180 sn** güncelleme gelmeyen kayıt stale sayılmalı (90 sn yapmayın — heartbeat ile yarışır): background service kaydı siler ve hücreye `RoamRiderLeft` yayar. Mobil ayrıca kendi tarafında 2 dk'dan eski sürücüleri haritadan düşürür (çifte emniyet).
- **Disconnect:** `OnDisconnectedAsync`'te kullanıcının presence kaydı silinir + `RoamRiderLeft` yayılır. Mobil, reconnect sonrası **kendiliğinden `StartRoaming`'i yeniden invoke eder** (sunucu tarafında oturumun connection-scoped olduğu varsayılmıştır).

---

## 1. Konum Gizliliği (SUNUCU TARAFLI — ZORUNLU)

| Mekanizma | Kural |
|---|---|
| **Grid-snap** | Client **gerçek** konumu gönderir. Sunucu broadcast/snapshot'a koymadan önce lat/lng'yi **0.0025° grid'e yuvarlar** (~250 m) ve `hash(userId, sessionSalt)` seed'li **deterministik jitter** (±~60 m) ekler. Deterministik olması önemli: her güncellemede farklı jitter, marker'ı titretir ve ortalama alınarak gerçek konum çıkarılabilir. `sessionSalt` StartRoaming'de üretilir, oturum boyunca sabittir. |
| **Hayalet modu** | `isGhost=true` → presence kaydı tutulur ama kullanıcı **hiçbir broadcast/snapshot'a dahil edilmez**; kendisi başkalarını görmeye devam eder. |
| **Seçici görünürlük** | `visibility`: `everyone` \| `friends` \| `none`. `friends` → güncelleme hücre grubuna değil yalnızca **arkadaş olan connection'lara** (`Clients.Users(friendIds)`) gönderilir; snapshot'larda da filtrelenir. `none` → ghost ile aynı davranış. |

---

## 2. SignalR Sözleşmesi — Faz 1 (mobil hazır, birebir bu imzalar)

### 2.1. Client → Server (invoke)

#### `StartRoaming(object payload)`
Mobil **tek object argüman** gönderir:

```jsonc
{
  "lat": 40.9923,          // gerçek konum (sunucuda snap'lenecek)
  "lng": 29.0243,
  "visibility": "everyone", // "everyone" | "friends" | "none"
  "isGhost": false,
  "motoType": "sport",      // opsiyonel — yoksa key hiç gelmez
  "ridingStyle": "touring"  // opsiyonel
}
```

Davranış:
1. Presence kaydı oluştur/güncelle (`LastSeenAt = now`).
2. Connection'ı `roam:geo:{hücre}` + 8 komşu grubuna ekle.
3. Çağırana **`RoamSnapshot`** gönder (3×3 penceredeki görünür sürücüler).
4. Ghost/none değilse kullanıcının kendi hücre grubuna **`RoamRiderUpdated`** yay.

> Aynı kullanıcıdan ikinci `StartRoaming` (reconnect senaryosu) hata değildir — kayıt üzerine yazılır, snapshot yeniden gönderilir.

#### `StopRoaming()`
Argümansız. Presence kaydını siler, gruplardan çıkarır, hücreye `RoamRiderLeft` yayar.

#### `UpdateRoamLocation(double lat, double lng, double? heading, double? speedKmh)`
Mobil **pozisyonel** gönderir: `[lat, lng]` veya `[lat, lng, heading, speedKmh]` (heading/speed yoksa 2 argüman gelir; varsa ikisi birden gelir, bilinmeyen 0.0 düşer). Yüksek frekanslı — hata durumunda client'a bir şey dönmeyin, sessizce loglayın.

Davranış: kaydı güncelle → snap uygula → hücre değiştiyse grup taşı + eski hücreye `RoamRiderLeft`, kullanıcıya yeni `RoamSnapshot` → görünürlük filtresiyle `RoamRiderUpdated` yay.

> **Sunucu taraflı throttle önerisi:** kullanıcı başına min 5 sn (mobil zaten 10-15-90 sn aralıklarla atar; kötü niyetli client'a karşı koruma).

### 2.2. Server → Client (event)

#### `RoamSnapshot` — tek object argüman
```jsonc
{
  "riders": [ /* RoamRiderDto[] — aşağıda */ ]
}
```
Ne zaman: StartRoaming yanıtı olarak + hücre değişiminde. (İleride Faz 3'te `meetups` alanı eklenecek; mobil bilinmeyen alanları yok sayar.)

#### `RoamRiderUpdated` — tek object argüman: `RoamRiderDto`
```jsonc
{
  "userId": 42,
  "fullName": "Emre Baş",
  "username": "emre",
  "profilePictureUrl": "https://...",
  "lat": 40.9925,          // SNAP'Lİ konum
  "lng": 29.0250,
  "heading": 135.0,         // opsiyonel, derece (kuzey=0)
  "speedKmh": 62.4,         // opsiyonel
  "motoType": "sport",      // opsiyonel
  "ridingStyle": "touring", // opsiyonel
  "isFriend": false,        // alıcıya göre hesaplanır
  "updatedAt": "2026-07-02T14:31:05Z"
}
```
> Mobil parser hem camelCase hem PascalCase key kabul eder ama **camelCase önerilir** (mevcut event'lerle tutarlı).

#### `RoamRiderLeft` — tek object argüman
```jsonc
{ "userId": 42 }
```
Ne zaman: StopRoaming, disconnect, TTL timeout, hücre terk (eski hücredeki dinleyicilere), ghost/none'a geçiş.

---

## 3. REST Sözleşmesi — Faz 1

Yanıt zarfı mevcut API'lerle aynı: `{ "success": bool, "message": string?, "data": ... }`

| Metod | Uç | Açıklama |
|---|---|---|
| GET | `/api/roam/nearby?lat=&lng=&radiusKm=` | Aktif (stale olmayan, görünür) sürücüler → `data: RoamRiderDto[]`. Konumlar **snap'li**. Ghost/none olanlar ve `friends` olup arkadaş olmayanlar dahil edilmez. Mobil bunu reconnect sonrası snapshot tazelemek için çağırır (default radiusKm=10). |
| GET | `/api/roam/settings` | `data: { "visibility": "everyone", "isGhost": false, "motoType": null, "ridingStyle": null }` |
| PUT | `/api/roam/settings` | Body yukarıdakiyle aynı şema. Kalıcı tercih (DB'de `RoamSettings` tablosu / User üzerine kolonlar). Aktif presence varsa yeni ayarlar ona da uygulanır. |

### Veri modeli önerisi

```
RoamSettings (veya User tablosuna kolonlar)
  UserId        int PK/FK
  Visibility    tinyint  NOT NULL DEFAULT 0   -- 0=everyone 1=friends 2=none
  IsGhost       bit      NOT NULL DEFAULT 0
  MotoType      nvarchar(32) NULL             -- sport|touring|cruiser|adventure|naked|scooter|other
  RidingStyle   nvarchar(32) NULL             -- relaxed|spirited|touring|offroad
```

Presence **DB'ye yazılmaz** (in-memory/Redis yeter) — Faz 5'teki karşılaşma (encounter) kaydı hariç.

---

## 4. Doğrulama Senaryoları (Faz 1)

1. İki kullanıcı aynı bölgede StartRoaming → ikisi de diğerini snapshot/`RoamRiderUpdated` ile ~10 sn içinde görür.
2. Yayınlanan koordinat gerçek konumdan farklı (snap'li) mi? Aynı kullanıcı için jitter sabit mi?
3. A uygulamayı kill eder → disconnect → B'ye `RoamRiderLeft` gider.
4. A 90 sn heartbeat atarken TTL düşmüyor; heartbeat kesilince 150-180 sn içinde `RoamRiderLeft`.
5. Hücre sınırı geçişi: A yeni hücreye girince yeni `RoamSnapshot` alır; eski hücredekilere `RoamRiderLeft` gider.
6. `visibility=friends`: arkadaş olmayan C, A'yı ne snapshot'ta ne event'te görür.
7. `isGhost=true`: A kimseye görünmez ama herkesi görür.
8. `GET /api/roam/nearby` SignalR'dan bağımsız doğru filtreli liste döner.

---

## 5. Gelecek Fazlar (mobilde HENÜZ YOK — ileriye dönük sözleşme özeti)

> **Güvenlik ilkesi (tüm fazların temeli):** Roaming üzerinden tanımadığın birine ilk temas YALNIZCA wave'dir (hazır selam, serbest metin yok). DM / sesli arama / intercom daveti ancak **mutual** olunca (wave karşılıklı kabul VEYA zaten arkadaş) açılır. Bu kural hem mobilde (kilitli butonlar) hem **backend'de** (mutual olmayan çifte roaming kaynaklı DM/call reddi) uygulanmalıdır. Rahatsız edici kullanıcı davranışı → kadın kullanıcılar kaçar → platform ölür; güvenlik burada retention stratejisidir.

### Faz 2 — Selamlaşma (wave) + block/report (BİRLİKTE ship edilir, block/report ertelenemez)
- invoke `SendRoamWave(targetUserId)` — rate-limit: aynı hedefe 5 dk'da 1; hedef offline ise push notification. Sunucu block ve shadow-limit kontrolü yapar.
- invoke `RespondRoamWave(fromUserId, accepted)` — kabulde çift **mutual** işaretlenir (DM/call kilidi + Faz 4 radar yetkisi için kalıcı sakla, ör. `RoamMutuals` tablosu).
- event `ReceiveRoamWave { fromUserId, fromFullName, fromProfilePictureUrl, sentAt }`, `RoamWaveAccepted { userId, fullName }`.
- **Block:** `POST /api/roam/block/{userId}` / `DELETE /api/roam/block/{userId}` — block edilen çift roaming'de **karşılıklı görünmez** (her iki yöne `RoamRiderLeft`, snapshot/broadcast filtresi) + wave/DM/call engellenir.
- **Report:** `POST /api/roam/report { targetUserId, reason }` — eşik aşımında hedefe otomatik **shadow-limit**: wave hakkı kısılır (ör. 24 saat), kullanıcıya belli edilmez. Raporlar moderasyon için saklanır.
- DM / sesli arama / intercom daveti **yeni sözleşme gerektirmez** (mevcut messagehub + `SendCallRequest` + voice-session akışları) — ama yukarıdaki mutual kuralı sunucuda da uygulanmalı.

### Faz 3 — Anlık buluşma / etkinlikler + cold start
- REST CRUD: `POST/GET/PUT/DELETE /api/roam/meetups`, `GET /api/roam/meetups/nearby`, `POST/DELETE /api/roam/meetups/{id}/join`, `POST /api/roam/meetups/{id}/announce`.
- SignalR (hücre gruplarına): `RoamMeetupCreated/Updated/Cancelled`; katılımcılara `RoamMeetupParticipantJoined/Left`, `RoamMeetupAnnouncement`.
- Spontane buluşmada default `expiresAt = startsAt + 3 saat`.
- **Cold start:** `GET /api/roam/spots` — backend-curated statik buluşma noktaları (bilinen moto kafeler/buluşma yerleri). Boş harita churn'üne karşı harita hiç kimse yokken bile içerik gösterir. Ek: "bölgende şu an N sürücü gezintide" push'u yalnızca yoğunluk eşiği aşılınca atılır.

### Faz 4 — Radar + filtreler + anlık görünürlük + home zone
- invoke `SetRoamVisibility(v)`, `SetRoamGhost(b)` — anlık değişim; kapanışa geçişte hücreye `RoamRiderLeft`.
- invoke `Subscribe/UnsubscribeRoamRadar(targetUserId)` — **yalnızca mutual** çiftlerde izinli, aksi halde reddet.
- event `RoamRadarUpdate { userId, lat, lng, heading, speedKmh, trail: [[lat,lng]×20] }` — **snap'siz**, 1-1 iletim.
- `GET /api/roam/nearby?...&motoType=&ridingStyle=` filtre parametreleri.
- **Home zone masking (Strava privacy zone deseni):** `PUT /api/roam/settings` body'sine `privacyZones: [{ lat, lng, radiusM }]` (maks 3). Kullanıcının gerçek konumu bir zone içindeyken sunucu onu **otomatik ghost** yapar: yayınlanmaz, snapshot'lara girmez, kendisi görmeye devam eder. Zone koordinatları hassas veridir — asla başka kullanıcıya sızmamalı.

### Faz 5 — Geçmiş + rozet + Doğrulanmış Sürücü
- Encounter üretimi **backend'de**: iki görünür roaming kullanıcısı <500 m'de ≥60 sn → `RoamEncounters` tablosuna kayıt (hücre bazlı periyodik tarama). Ghost/none taraf kaydedilmez.
- `GET /api/roam/history`, `GET /api/roam/history/{sessionId}/encounters`, `GET /api/roam/badge/{userId}` → `{ totalSessions, totalEncounters, totalWaves, badgeLevel, isVerifiedRider, totalRecordedKm }`.
- **Doğrulanmış Sürücü:** kullanıcının kayıtlı sürüş toplam km'si (ride history) eşiği aşınca (ör. 200 km) otomatik `isVerifiedRider=true`. `RoamRiderDto`'ya `isVerifiedRider` alanı eklenir; hiç sürüş kaydı olmayan hesap client'ta "yeni hesap" olarak etiketlenir. Amaç: motoru olmayan sahte/taciz hesabının maliyetini yükseltmek.
