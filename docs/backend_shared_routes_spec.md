# Paylaşılan Rotalar API (Routes Sekmesi)

> Mobil "Rotalar" sekmesinin backend sözleşmesi. Kullanıcılar kaydettikleri sürüşleri (`/api/rides`)
> **rota olarak paylaşır**; diğerleri keşfeder, beğenir, yıldızlar, foto görür ve aynı rotayı planlar.
> **Uygulandı ve uçtan uca test edildi — 2026-07-11.** (Bu doküman backend'in uyguladığı nihai halidir;
> mobil karşılığı: `docs/mobile_routes_plan.md`.)

## Mimari

- **SharedRoute = ride'dan SNAPSHOT, bağımsız kaynak.** Paylaşım anında ride'ın istatistikleri +
  geometrisi kopyalanır. Ride sonradan silinirse SharedRoute yaşar, `sourceRideId` null'a düşer.
- **Polyline'ı backend üretir:** ride'ın `points` dizisinden Douglas-Peucker ile sadeleştirilmiş
  **polyline6** (Google encoded, precision 6, hedef ≤1500 karakter). `Helpers/RoutePolyline.cs`.
- **`routeImageUrl`'i backend üretir:** `Helpers/MapboxStaticImageBuilder.Build` — Mapbox Static Images,
  grup turlarıyla aynı pipeline. URL path'inde `600x240@2x` boyut segmenti bulunur (mobil tam ekranda
  `1280x640`'a yükseltir). Token yok/geçersizse `null` → mobil placeholder.
- Yanıt zarfı: `{ success, message, data, statusCode, errors, meta }` (`ServiceResponse<T>`).
- Auth: Bearer JWT (tümü `[Authorize]`).

## Katmanlar

| Dosya | Rol |
|---|---|
| `Entities/SharedRoute.cs`, `SharedRouteLike.cs`, `SharedRouteRating.cs` | Entity'ler |
| `Entities/Enums/RouteType.cs` | Forest/Slope/Mountain/City/Speed |
| `Helpers/RoutePolyline.cs` | points → Douglas-Peucker → polyline6 |
| `Services/SharedRouteService.cs` (+ `Interfaces/ISharedRouteService.cs`) | İş mantığı |
| `Controllers/RoutesController.cs` | `/api/routes` uçları |
| `DTOs/RouteDTOs/*` | DTO'lar |
| Migration `AddSharedRoutes` | 3 tablo + unique(SourceRideId) |

## Veri Modeli

```
SharedRoute(Id, OwnerId→User[Cascade], SourceRideId?→RideHistory[SetNull, UNIQUE],
  Title(60), Description?(280),
  DistanceKm, DurationSeconds, AvgSpeedKmh?, MaxSpeedKmh?, StartCity?, EndCity?,
  StartLat, StartLng, EndLat, EndLng,          -- "Bu Rotayı Planla" için zorunlu
  Polyline(text, polyline6), RouteImageUrl?,   -- image okuma anında üretilir, kolonda persist edilmez
  PhotosJson?(text), RouteTypesJson?(text),    -- kullanıcı foto URL'leri + rota tipleri
  IsPublic(=true), ShowStats(=true), CreatedAt)
SharedRouteLike(SharedRouteId, UserId)         PK composite, rota silinince Cascade
SharedRouteRating(SharedRouteId, UserId, Stars 1-5, CreatedAt, UpdatedAt)  PK composite
```

- **Soft-delete uyumu:** ride'lar soft-delete (`RideHistory.IsDeleted`). DB SET NULL yalnız hard-delete'te
  tetiklendiği için `RidesController.Delete` soft-delete anında ilgili SharedRoute'ların `SourceRideId`'sini
  elle null'lar.
- **Unique(SourceRideId):** aynı ride ikinci kez paylaşılamaz. PostgreSQL null'ları distinct sayar →
  ride silindikten sonra (null) sorun olmaz.

## DTO (camelCase — mobil parser)

```jsonc
{
  "id": 1, "sourceRideId": 1,
  "title": "Şile Sahil Turu", "description": "Virajlı, manzaralı",
  "distanceKm": 42.5, "durationSeconds": 3600, "avgSpeedKmh": 60, "maxSpeedKmh": 95,
  "startCity": "İstanbul", "endCity": "Şile",
  "startLat": 41.02, "startLng": 29.01, "endLat": 41.17, "endLng": 29.61,
  "polyline": "_etfmA...",        // yalnız detay + create/update yanıtı; feed'de null
  "routeImageUrl": "https://api.mapbox.com/.../static/path-.../auto/600x240@2x?access_token=...",
  "photos": ["/uploads/a.jpg"],   // kullanıcının eklediği foto URL'leri
  "routeTypes": ["mountain","speed"],
  "isPublic": true, "showStats": true,
  "createdAt": "2026-07-11T18:31:45Z",
  "likeCount": 1, "commentCount": 0, "riddenCount": 0, "likedByMe": true,
  "averageRating": 5, "ratingCount": 1, "myRating": 5,
  "owner": {
    "id": 4, "displayName": "Emre Baş", "avatarUrl": "/uploads/...",
    "riderStats": { "totalSharedRoutes": 1, "totalRides": 1, "totalDistanceKm": 42.5 }  // yalnız detay
  }
}
```

- **`showStats=false`:** sahibi dışındaki kullanıcılara `avgSpeedKmh`/`maxSpeedKmh` `null` döner
  (`distanceKm`/`durationSeconds` korunur — kart ve mesafe filtresi için gerekli). Sahibi her zaman görür.
- **`isPublic=false`:** rota yalnız sahibinin `GET /api/routes/me` listesinde görünür; feed/nearby'a düşmez.
- `commentCount` artık silinmemiş yorum sayısıdır (Faz 2 ✅); `riddenCount` (Faz 3) şimdilik `0`.

## Endpoint'ler

| Metod | Uç | Not |
|---|---|---|
| POST | `/api/routes` | Body `{rideId, title, description?, photos?[], routeTypes?[], isPublic?, showStats?}`. Ride ownership + points doğrulanır; snapshot + polyline6 + image üretilir. Aynı ride → **409**. → **201** `SharedRouteDto` |
| GET | `/api/routes?page=&limit=&sort=newest\|popular&q=&minKm=&maxKm=&scope=` | Feed. `q`: başlık/başlangıç/bitiş şehri ILIKE. `popular`: likeCount ağırlıklı. `scope`: aşağıda. → `{total, items}` |
| GET | `/api/routes/nearby?lat=&lng=&radiusKm=100&page=&limit=&scope=` | Başlangıç noktasına Haversine mesafeyle sıralı (bounding-box ön-filtre). `scope` burada da geçerli. → `{total, items}` |
| GET | `/api/routes/me?page=&limit=` | Kendi rotalarım (private dahil) |
| GET | `/api/routes/{id}` | Tam detay (polyline + owner.riderStats) |
| PATCH | `/api/routes/{id}` | Sahibi metaveri düzenler `{title?, description?, photos?, routeTypes?, isPublic?, showStats?}` (geometri değişmez) |
| DELETE | `/api/routes/{id}` | Yalnız owner → **204** (başkası → 403) |
| POST | `/api/routes/{id}/like` | Beğen (idempotent) |
| DELETE | `/api/routes/{id}/like` | Beğeniyi geri al (idempotent) |
| PUT | `/api/routes/{id}/rating` | Body `{stars: 1-5}` — ver/güncelle → güncel DTO |
| DELETE | `/api/routes/{id}/rating` | Değerlendirmemi kaldır |
| GET | `/api/users/{id}/rider-stats` | Profil entegrasyonu (Faz 3) → `RiderStatsDto` |
| GET | `/api/routes/{id}/comments?page=&limit=` | Yorumlar, en yeni üstte → `{total, items: RouteCommentDto[]}` |
| POST | `/api/routes/{id}/comments` | Body `{text}` (1-500 karakter) → oluşturulan `RouteCommentDto` |
| DELETE | `/api/routes/{id}/comments/{commentId}` | Yalnız yorumun sahibi VEYA rotanın sahibi (soft delete); başkası → 403 |

- **`RouteCommentDto`:** `{id, routeId, user: {id, displayName, avatarUrl}, text, createdAt}` —
  `user`, `RouteOwnerDto` şemasını yeniden kullanır (`riderStats` null).

- **Foto yükleme:** mevcut `POST /api/media/upload` (`{data: url}`) ile yüklenir, dönen URL'ler
  `photos[]` içinde POST/PATCH gövdesine konur.
- **Block:** engellediğin kullanıcıların rotaları feed/nearby'dan filtrelenir.

### Kapsam filtresi `?scope=` (2026-07-26)

Anasayfa post feed'iyle **aynı sözleşme** (`global|country|friends|mine`, case-insensitive,
geçersiz/boş → `global`). `GET /api/routes` ve `/api/routes/nearby` kabul eder.

| `scope` | Anlam |
|---|---|
| `global` (varsayılan) | Tüm public rotalar |
| `country` | Rota sahibinin `User.Country`'si istek yapanla aynı (ISO alpha-2). Kullanıcının ülkesi yoksa 200 + boş liste |
| `friends` | Takip ettiklerimin public rotaları + kendi public rotalarım |
| `mine` | Yalnız kendi rotalarım, **private dahil** (`/api/routes/me` ile aynı küme) |

Mobil: `RoutesFeedState.scope` (FeedScope enum'ı anasayfa feed'iyle paylaşılır) →
`RoutesApi` `scope` query param'ı; çipler `RoutesPage._buildScopeChips`.
`User.Country`, anasayfa feed'i açıldığında oturum başına bir kez cihaz locale'inden
`PUT /api/profile/me/country` ile gönderilir (yeni istek gerekmez).

## Sonraki fazlar

- **Faz 2 (✅ 2026-07-18):** `GET/POST/DELETE /api/routes/{id}/comments` — yukarıdaki tabloya eklendi.
- **Faz 3:** `POST /api/routes/{id}/ridden`, `GET /api/routes/{id}/riders` ("ben de sürdüm";
  DTO'da `riddenCount` hazır).

## Doğrulama durumu (2026-07-11, tümü ✅)

POST→201 & snapshot/polyline6/image doğru · aynı ride→409 · detay polyline+riderStats · `q`/`minKm`/`maxKm`
filtreleri · nearby mesafe sıralı · like & rating idempotent + agrega · `showStats=false` non-owner'a hız gizler ·
ride soft-delete→`sourceRideId:null` · non-owner delete→403 · owner delete→204. Polyline6 decode giriş
koordinatlarıyla birebir eşleşti.
