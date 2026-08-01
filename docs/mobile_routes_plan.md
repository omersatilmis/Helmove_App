# Mobil Plan — Routes Sekmesi (Paylaşılan Rotalar)

> Bottom bar 2. sekme: eski Instagram-tarzı "Keşfet" post grid'inin yerine **Rotalar** — kullanıcılar kaydettikleri sürüşleri rota olarak paylaşır, keşfeder, beğenir ve aynı rotayı planlar. Backend sözleşmesi: **`docs/backend_shared_routes_spec.md`** (senkron tutulmalı).
>
> Son güncelleme: 2026-07-12 — **Backend hazır ve test edildi (2026-07-11)**; mobil, genişletilmiş sözleşmeye hizalandı (rating, routeTypes, isPublic/showStats, sort=popular, photos gösterimi). Uçtan uca test edilebilir durumda.

---

## 0. Ürün Kararları (kullanıcı onaylı)

1. **Kart sosyal post yapısında**: owner header (avatar + isim + tarih) → rota görseli → rota adı → rota/km/süre satırı → beğeni/yorum/paylaş aksiyon satırı. "Devamı gelecek" (yorumlar Faz 2).
2. **Tek tuşla solo rota kaydı (free ride)**: navigasyon/grup sürüşü gerekmeden Rotalar sekmesindeki "Sürüşe Başla" FAB'ı ile kayıt başlar, harita üzerinde iz çizilir, "Bitir" ile kaydedilir + paylaşma prompt'u gelir.
3. **Kullanıcı arama korundu**: eski keşfetin `DiscoverSearchPage`'i Rotalar AppBar'ındaki `person_search` ikonuna taşındı (`/routes/user-search`).
4. Paylaşma tetikleyicileri: ride history detayı ("paylaş" app bar butonu) + her kayıt bitişinde snackbar prompt'u (navigasyonlu VE serbest sürüş).

---

## 1. Faz 1 — TAMAMLANDI (2026-07-10, mobil)

### Kod haritası — `lib/features/routes/`

```
data/
  api/routes_api.dart                       # REST CRUD + like; 409 → "zaten paylaşılmış"
  models/shared_route_model.dart            # SharedRouteModel + RouteOwnerModel (fromJson)
  repositories/routes_repository_impl.dart
domain/
  entities/shared_route_entity.dart         # tek entity (summary ayrı değil; polyline/riderStats nullable)
  entities/route_owner_entity.dart          # RouteOwnerEntity + RiderStats
  repositories/routes_repository.dart       # Either<Failure,...>; RoutesSort, SharedRoutesPage
presentation/
  bloc/routes_feed/                         # RoutesFeedBloc — DiscoverRidesBloc deseni:
                                            # debounce(400ms).switchMap arama, sayfalama,
                                            # feed|nearby mod, optimistic like, lokal update event'i
  bloc/route_detail/route_detail_bloc.dart  # load + optimistic like + delete (tek dosya)
  pages/routes_page.dart                    # arama + Keşfet/Yakındakiler toggle + mesafe chip'leri
                                            # + sonsuz kaydırma + "Sürüşe Başla" FAB
  pages/route_detail_page.dart              # kapak + fullscreen InteractiveViewer + stats grid
                                            # + owner card + "Bu Rotayı Planla" + sil (owner)
  widgets/shared_route_card.dart            # sosyal post kartı
  widgets/route_stats_grid.dart             # ride_history _StatsGrid deseninin kopyası
  widgets/share_route_sheet.dart            # başlık+açıklama formu → repository.shareRide
```

### Değiştirilen mevcut dosyalar

| Dosya | Değişiklik |
|---|---|
| `lib/app/app_router.dart` | Branch 1: `/discover` → `/routes` (+ `user-search`, `:routeId` alt route'ları); DiscoverPage import'u kalktı |
| `lib/app/bottom_bar.dart` | Label `l10n.bottomNavRoutes` ("Rotalar"); ikonlar şimdilik `ic_discover1/2.png` (asset gelince `ic_routes1/2.png`) |
| `lib/features/map/presentation/widgets/navigation_overlay.dart` | `/discover` → `/routes` (tek dış referanstı) |
| `lib/features/map/presentation/providers/map_state.dart` | + `lastSavedRide` (RideEntity?, rideSaved ile birlikte temizlenir), + `isFreeRiding` |
| `lib/features/map/presentation/providers/map_event.dart` | + `MapStartFreeRide`, `MapStopFreeRide` |
| `lib/features/map/presentation/providers/map_bloc.dart` | Kayıt durdurma ortak `_stopAndPersistRecording`'e alındı; `createRide` dönüşü (id'li) `lastSavedRide`'a yazılır; free ride handler'ları |
| `lib/features/map/presentation/pages/map_page.dart` | `freeRideRequestNotifier` dinleyicisi; trail çizimi `isNavigating \|\| isFreeRiding`; kayıt HUD'u (kırmızı nokta + hız + Bitir); kayıt sonrası "Paylaş" aksiyonlu snackbar |
| `lib/features/ride_history/presentation/pages/ride_detail_page.dart` | AppBar'a paylaş butonu (`AppFrostedButton`, `ios_share`) → ShareRouteSheet |
| `lib/core/di/injection_container.dart` | RoutesApi/Repository lazySingleton + bloclar factory (deferred features, Discover bloğu yanı) + logout unregister |
| `lib/l10n/app_tr.arb` / `app_en.arb` | + `bottomNavRoutes` ("Rotalar"/"Routes") |

YENİ köprü: `lib/core/utils/free_ride_notifier.dart` — `freeRideRequestNotifier` (RoutesPage FAB → MapPage; MapBloc branch'ler arası paylaşılmadığı için ValueNotifier köprüsü, feedFabVisibleNotifier deseni).

### Kritik tasarım kararları
- **SharedRoute = ride'dan snapshot** (bağımsız kaynak); polyline + routeImageUrl **backend üretir** (eski kayıtlı sürüşler de paylaşılabilsin diye; mobil createRide zaten tam points gönderiyor).
- Detay haritası **statik görsel + tam ekran InteractiveViewer** (GroupRideDetailPage deseni) — canlı MapWidget değil.
- "Bu Rotayı Planla": `RoutePlannerArgs(start/end LocationEntity)` → `/communication/route-planner` push → MapSharedRouteLoaded rota hesaplar.
- Tek entity (summary sınıfı yok): feed'de polyline/riderStats null gelir, detay tamamlar. Detay route'una `extra` ile summary geçilir → kapak anında çizilir.
- Usecase katmanı atlandı; bloc'lar repository'yi doğrudan kullanır (ride_history deseni).
- Eski discover feature'ı SİLİNMEDİ: grid sayfaları dead code (router'dan koptu), `DiscoverSearchPage` + `DiscoverBloc` arama tarafı kullanımda. Fiziksel temizlik Faz 3.

---

## 1b. Sözleşme Hizalaması — TAMAMLANDI (2026-07-12)

Backend, Faz 1 sözleşmesinin üstüne şunları da uyguladı; mobil hizalandı:

| Backend özelliği | Mobil karşılığı |
|---|---|
| `routeTypes` (forest/slope/mountain/city/speed) | `RouteType` enum (TR etiketler: Orman/Yokuş/Dağ/Şehir/Hız); share sheet'te FilterChip çoklu seçim; detayda chip'ler |
| `isPublic` / `showStats` | Share sheet'te iki SwitchListTile; `showStats=false` → hız alanları null gelir, stats grid zaten koşullu (otomatik gizlenir) |
| Yıldız rating (`PUT/DELETE /api/routes/{id}/rating`) | **Semantik (2026-07-12 revizyonu): yıldız ROTA SAHİBİNİN kendi rotası hakkındaki değerlendirmesidir** — paylaşma formunda verilir (POST sonrası ayrı PUT ile gönderilir), detayda sahibi güncelleyebilir, diğerleri salt-okunur görür ("Rota sahibinin puanı"). Diğer sürücülerin etkileşimi beğenidir. Kartta ★ rozeti = sahibin puanı. **Backend'e not: non-owner'ın PUT rating isteği reddedilmeli** (mobil engelliyor ama API açık) |
| `sort=popular` | Feed filtre barında Yeni/Popüler ChoiceChip'leri (`RoutesSortChanged` event) |
| `photos[]` | Detayda `_PhotoStrip` (yatay şerit + tam ekran görüntüleyici). **Foto YÜKLEME UI'ı henüz yok** — Faz 2 işi (`POST /api/media/upload` → URL'ler share/PATCH body'sine) |
| `PATCH /api/routes/{id}` | Mobilde düzenleme UI'ı henüz yok — Faz 2 işi |
| `routeImageUrl` 600x240@2x | Mevcut `toMapboxStaticSize` akışıyla uyumlu (kartta ham, tam ekranda 1280x640) |
| Block filtresi feed'de | Backend tarafında otomatik; mobil işi yok |

## 1c. Rotalarım + Foto/Düzenleme — TAMAMLANDI (2026-07-12)

Kullanıcının yazdığı `lib/features/my_routes/` (Rotalarım: Geçmiş / Planlanan sekmeleri) üzerine:

- **Ortak kart** `my_routes/presentation/widgets/my_route_card.dart` — SharedRouteCard görsel dili (kapak + başlık + info satırı), sosyal öğesiz; kapak sağ üstünde ⋮ menü (Sil), altta aksiyon butonu. Geçmiş kartı: **Paylaş** (ShareRouteSheet) / paylaşılmışsa "Paylaşıldı" rozeti + "Rotayı Gör"; menüden sürüş silme. Planlanan kartı: **Haritada Aç** + Sil.
- **Planlanan rotalar remote'a taşındı** (`/api/saved-routes`): `SavedRouteEntity` id int + name + routeImageUrl; `SavedRouteRemoteDatasource` (ham JSON, zarf yok); eski SharedPreferences kayıtları ilk açılışta tek tek POST edilip lokalden düşürülür (yarıda kesilirse çift kayıt oluşmaz); logout'ta provider temizlenir (önceki kullanıcının rotaları görünmez).
- **Foto ekleme**: `routes/presentation/widgets/route_photos_field.dart` — galeri (image_picker) → anında `MediaApi.uploadImage` → thumbnail şeridi (maks 5, çıkarma + spinner); ShareRouteSheet'e eklendi, `photos[]` POST'a gidiyor.
- **Düzenleme (PATCH)**: `RoutesApi.updateRoute` + `EditRouteSheet` (başlık/açıklama/tipler/fotolar/isPublic/showStats — geometri değişmez); detay owner menüsünde "Düzenle"; `RouteDetailRouteUpdated` event'i ile state güncellenir.
- `RideEntity`'ye `routeImageUrl` + `sharedRouteId` nullable alanları eklendi (backend dönene kadar null → kartta placeholder / rozet yok).

**Backend TODO (açık):** ① `/api/rides` DTO'larına `routeImageUrl` (RideHistory'ye Polyline kolonu + MapboxStaticImageBuilder — SavedRoutes deseni); ② ride DTO'suna `sharedRouteId?`; ③ non-owner rating reddi.

## 1d. Kapsam Filtreleri — TAMAMLANDI (2026-07-26)

Anasayfa feed'indeki çiplerin aynısı Rotalar sekmesine geldi: **Global / Ülkem / Arkadaşlar / Rotalarım**.

- `FeedScope` enum'ı (`features/content/posts/domain/entities/feed_scope.dart`) **yeniden kullanıldı** —
  wire değerleri (`?scope=global|country|friends|mine`) iki feed'de birebir aynı. Etiket farkı için
  `routes/presentation/routes_scope_l10n.dart` → `routesLabel` (mine = "Rotalarım"); metot adı `label`
  değil ki anasayfanın `FeedScopeL10n.label`'ı ile çakışmasın.
- Bloc: `RoutesFeedState.scope` + `RoutesScopeChanged` event → aktif mod korunarak baştan yükleme.
  Scope hem Keşfet hem **Yakındakiler** isteğine eklenir (yarıçapın üstüne biner), load-more'da da taşınır.
- UI: arama çubuğunun altında yatay çip şeridi (`_buildScopeChips`, feed_page ile aynı görsel dil).
- Backend: `RoutesController` `scope` param'ı + `SharedRouteService.BuildScopedQueryAsync`
  (post feed'iyle aynı semantik; `mine` private rotaları da içerir, block filtresi `mine` dışında uygulanır).
  **Migration gerekmez** — `User.Country` ve `Follow` mevcut.

## 2. Sonraki Fazlar

- **Faz 2 — Yorumlar + düzenleme + foto yükleme**: detayda yorum listesi/yazma (backend comments uçları gelecek), karttaki yorum butonu detaya scroll; rota düzenleme sheet'i (PATCH — başlık/açıklama/tipler/görünürlük); share sheet + düzenlemede foto ekleme (`/api/media/upload`).
- **Faz 3 — Topluluk + temizlik**: "ben de sürdüm" (`/ridden` + detayda sürücü avatar şeridi — backend uçları gelecek), `GET /api/users/{id}/rider-stats` profil entegrasyonu (uç HAZIR), `RideRepositoryImpl.createRide`'a client-side `PolylineCodec.encode`, eski discover grid kodunun + `GetExploreUseCase`'in silinmesi, `ic_routes1/2.png` asset'i.

---

## 3. Doğrulama (Faz 1 — backend hazır olunca)

1. Bottom bar 2. sekme → Rotalar; pull-to-refresh + sonsuz kaydırma; kart görselleri grup turu kartlarıyla aynı görünümde.
2. Kart: beğeni optimistic toggle (offline'da geri alınır); paylaş → sistem paylaşım sheet'i; tap → detay (kapak anında, riderStats sonra).
3. Detay: kapak → tam ekran zoom (1280x640); stats ride ile tutarlı; owner kartı → `/profile/:id`; "Bu Rotayı Planla" → planner start/end dolu açılır.
4. Ride history detayı → paylaş → sheet → başarı + "Gör" → detay; aynı ride tekrar → 409 mesajı.
5. **Free ride**: Rotalar FAB → harita açılır + "Rota kaydediliyor" HUD + iz çizilir; Bitir → "Sürüş kaydedildi... Paylaş" snackbar → sheet → feed'de görünür.
6. Navigasyonlu sürüş bitişinde de aynı paylaş prompt'u.
7. Kendi rotasını sil (detay menü) → onay → feed'e dönüş; AppBar kullanıcı arama eskisi gibi çalışır; navigasyon overlay menüsünden "Rotalar" → `/routes`.
8. `routeImageUrl` null → motosiklet ikonu placeholder; logout/login → DI reset sonrası sekme hatasız.
