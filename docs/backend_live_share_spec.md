# Backend Rehberi — Canlı Konum Paylaşımı (Live Share, premium)

> Hedef: Plus+ kullanıcı sürüşünü **tek yönlü, link tabanlı** olarak yayınlar; `helmove://track/{token}` linkine sahip olan (Helmove uygulaması yüklü) herkes yayıncının konumunu haritada canlı izler. Roaming'in aksine karşılıklı değildir — izleyici görünmez, yalnızca izler. Web/https link YOK, yalnızca uygulama içi custom scheme.

Bu doküman backend ekibi içindir. **Mobil taraf tamamen hazır** (`lib/features/live_share/**`, `SignalRService` Share* metod/event'leri, `helmove://track/{token}` deep link) ve aşağıdaki sözleşmeye göre kodlanmıştır — hub metod adları, payload key'leri ve REST uçları birebir bu şekilde implemente edilmelidir.

---

## 0. Mimari Özet

- **Yeni hub AÇILMAYACAK.** Roaming/live-ride ile aynı ilke: tüm Share* metod/event'leri mevcut **`callhub`** üzerine eklenir.
- **Oturum modeli:** Yayıncı `POST /api/live-share/sessions` ile bir oturum açar (`sessionId` + rastgele, tahmin edilemez **`token`** — ör. 22+ karakter URL-safe rastgele string, UUID değil tercihen `crypto`-güvenli). SignalR grubu `share:{token}`. Yayıncı `StartLocationShare(sessionId)` ile gruba **yayıncı** olarak, izleyiciler `JoinShareGroup(token)` ile gruba **dinleyici** olarak katılır.
- **Yayıncı → grup:** `UpdateShareLocation(sessionId, lat, lng, heading, speedKmh)` yüksek frekanslı invoke; sunucu `sessionId`'den `token`'ı çözüp `share:{token}` grubuna `ShareLocationUpdate` yayar. **Grid-snap YOK** — bu özellik zaten kullanıcının bilerek/isteyerek tam konumunu paylaşmasıdır (roaming'in aksine).
- **Premium doğrulama sunucu tarafında zorunlu:** `POST /api/live-share/sessions` çağrısında kullanıcının aktif Plus/Pro entitlement'ı kontrol edilmeli (mevcut `/api/subscription/status` ile aynı kaynak). Free kullanıcı 403 alır. Mobil tarafta da gate var (`TierLimits.canShareLiveLocation`) ama bu yalnızca UX — sunucu asıl bariyer.
- **TTL / temizlik:** Yayıncı `UpdateShareLocation` göndermeyi 150 sn (LiveShareCleanupWorker.SessionTtl) kesersen oturum stale sayılır — mobil 45 sn keepalive gönderdiği için eşik ~3 kayıp beat toleranslıdır → arka plan servis oturumu `ended` işaretler, gruba `ShareEnded` yayar. Ayrıca **maksimum oturum süresi** öner (ör. 6 saat) — sonsuza kadar açık kalan yayın olmasın.
- **Disconnect:** Yayıncının bağlantısı koparsa (uygulama kapanır/kill) oturum hemen `ended` yapılmaz — kısa TTL (ör. 2 dk) beklenir (mobil kısa kesintide reconnect edip kaldığı yerden `UpdateShareLocation` göndermeye devam eder). TTL aşılırsa `ShareEnded` yayınla.
- **Görünürlük:** Token bilen HERKES izleyebilir (kimlik doğrulama gerektirmeyebilir — link WhatsApp'ta paylaşılabilir); ama `JoinShareGroup`/`ShareLocationUpdate` yine de mevcut callhub bağlantısı (login olmuş bir Helmove kullanıcısı) üzerinden gider, çünkü mobil tarafta izleyici de uygulama içinden `LiveTrackPage` açıyor. Token'ın kendisi zaten yetkilendirme — ekstra "davet" akışı yok.

---

## 1. SignalR Sözleşmesi (mobil hazır, birebir bu imzalar)

### 1.1. Client → Server (invoke)

#### `StartLocationShare(string sessionId)`
Yayıncı, REST'ten aldığı `sessionId`'yi tek argüman olarak gönderir.

Davranış:
1. `sessionId`'nin bu kullanıcıya ait ve `ended` olmadığını doğrula.
2. Connection'ı `share:{token}` grubuna **yayıncı** olarak ekle (opsiyonel: ayrı bir `share:{token}:publisher` grubu tutup yalnızca izleyici sayısını hesaplamak için kullanılabilir).
3. Oturumun `lastUpdatedAt`'ini şimdiye çek.

#### `StopLocationShare(string sessionId)`
Yayıncı paylaşımı durdurur. Oturumu `ended` işaretle, `share:{token}` grubuna **`ShareEnded`** yay, connection'ı gruptan çıkar.

#### `UpdateShareLocation(string sessionId, double lat, double lng, double heading, double speedKmh)`
Mobil **her zaman 4 pozisyonel argüman** gönderir (heading/speed bilinmiyorsa `0.0`). Yüksek frekanslı — hata durumunda client'a bir şey dönmeyin, sessizce loglayın.

Davranış: `sessionId` sahibini doğrula → `lastUpdatedAt` güncelle → `share:{token}` grubuna **`ShareLocationUpdate`** yay (aşağıdaki `ShareLocationDto`).

> **Sunucu taraflı throttle önerisi:** oturum başına min ~3 sn (mobil adaptif profille 10-15-90 sn aralıklarla atar; kötü niyetli client'a karşı koruma).

#### `JoinShareGroup(string token)`
İzleyici, deep link'ten aldığı `token`'ı gönderir.

Davranış:
1. `token`'a ait aktif (ended olmayan) oturumu bul; yoksa hata dönebilir (mobil "Bağlanılıyor…" durumunda kalır, timeout ile "yayın yok" gösterilebilir — ileride iyileştirilebilir).
2. Connection'ı `share:{token}` grubuna **izleyici** olarak ekle.
3. Çağırana son bilinen konumla **`ShareSnapshot`** gönder (oturum yeni başladıysa henüz konum yoksa boş/atla).
4. (Opsiyonel) Yayıncıya güncel izleyici sayısıyla `ShareLocationUpdate`'e `viewerCount` ekleyerek bildir.

#### `LeaveShareGroup(string token)`
İzleyici izlemeyi bırakır. Connection'ı gruptan çıkar.

### 1.2. Server → Client (event)

#### `ShareSnapshot` — tek object argüman, `ShareLocationDto`
`JoinShareGroup` yanıtı olarak izleyiciye gönderilir (son bilinen konum).

#### `ShareLocationUpdate` — tek object argüman, `ShareLocationDto`
```jsonc
{
  "token": "aB3xQ...",
  "publisherUserId": 42,
  "publisherName": "Emre Baş",
  "publisherAvatarUrl": "https://...",
  "lat": 40.9925,           // GERÇEK konum (snap YOK — roaming'den farklı)
  "lng": 29.0250,
  "heading": 135.0,          // opsiyonel, derece (kuzey=0)
  "speedKmh": 62.4,          // opsiyonel
  "viewerCount": 2,          // opsiyonel
  "updatedAt": "2026-07-18T14:31:05Z"
}
```
> Mobil parser hem camelCase hem PascalCase key kabul eder ama **camelCase önerilir**.

#### `ShareEnded` — tek object argüman
```jsonc
{ "token": "aB3xQ...", "reason": "stopped" }  // reason: "stopped" | "expired" | "ttl"
```
Ne zaman: `StopLocationShare`, TTL timeout, maksimum oturum süresi aşımı.

---

## 2. REST Sözleşmesi

Yanıt zarfı mevcut API'lerle aynı: `{ "success": bool, "message": string?, "data": ... }`

| Metod | Uç | Açıklama |
|---|---|---|
| POST | `/api/live-share/sessions` | **Yetki: Plus+ zorunlu** (403 free kullanıcıda). Body yok. `data: { "sessionId": 123, "token": "aB3xQ..." }`. `token` tahmin edilemez rastgele string (kripto güvenli RNG, min 128 bit entropi). |
| POST | `/api/live-share/sessions/{id}/end` | Yayıncı REST üzerinden de durdurabilir (SignalR bağlı değilse fallback). Oturumu `ended` işaretler, bağlıysa `share:{token}` grubuna `ShareEnded` yayar. |
| GET | `/api/live-share/sessions/{token}` | (Opsiyonel, ileride web/paylaşım önizlemesi için) Public — auth gerektirmez. `data: { "active": bool, "publisherName": ..., "lastLocation": ShareLocationDto? }`. Mobil şu an bunu kullanmıyor (SignalR ile alıyor) ama ileride "yayın var mı" ön kontrolü için faydalı. |

### Veri modeli önerisi

```
LiveShareSession
  Id              int PK
  PublisherUserId int FK
  Token           nvarchar(64) UNIQUE NOT NULL   -- index şart, tahmin edilemez
  Status          tinyint NOT NULL DEFAULT 0      -- 0=active 1=stopped 2=expired
  StartedAt       datetime2 NOT NULL
  EndedAt         datetime2 NULL
  LastUpdatedAt   datetime2 NULL                  -- son UpdateShareLocation zamanı, TTL için
  LastLat         float NULL
  LastLng         float NULL
  LastHeading     float NULL
  LastSpeedKmh    float NULL
```

Konum geçmişi **DB'ye yazılmaz** (yalnızca son bilinen konum tutulur) — bu bir "canlı takip" özelliği, rota kaydı değil (rota kaydı zaten `RideHistory`'de ayrı var).

---

## 3. Doğrulama Senaryoları

1. Free kullanıcı `POST /api/live-share/sessions` → 403.
2. Plus kullanıcı oturum açar → `token` alır → `StartLocationShare` → `UpdateShareLocation` gönderir.
3. İkinci cihazda (veya aynı hesap değil, herhangi bir Helmove kullanıcısı) `helmove://track/{token}` açar → `LiveTrackPage` → `JoinShareGroup(token)` → ~birkaç saniye içinde `ShareLocationUpdate` akışı başlar, marker hareket eder.
4. Yayıncı "Paylaşımı durdur" → izleyicide `ShareEnded` gelir, "Yayın sona erdi" gösterilir.
5. Yayıncı `UpdateShareLocation` göndermeyi keser (uygulama kill) → ~150 sn içinde TTL ile `ShareEnded`.
6. Geçersiz/eski `token` ile `JoinShareGroup` → hata, izleyici sonsuza "Bağlanılıyor…" da kalmamalı (ileride timeout eklenebilir).
7. Aynı `token` ile birden fazla izleyici katılabilir; hepsi aynı `ShareLocationUpdate` akışını alır.
