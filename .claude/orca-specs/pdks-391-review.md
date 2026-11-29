# #391 denetim — 6-D1 + 6-D2 (salt okuma, 2026-11-29)

**Sonuç:** Engel yok. 1 küçük Düzeltilmeli (6-D2 test/çeviri gerçek veri biçimine uymuyor), 4 Not.
Davranış doğru: uyarı yalnız canlı + `null` iken çıkıyor, eleme önceliği doğru, aktif kişi/ziyaretçi elenmiyor, render döngüsü riski yok.

Koşulan testler: `npx vitest run convex/pdksLiveAvailability.test.ts src/hooks/usePdksSnapshot.live.test.ts src/pages/PDKSRecords.render.test.tsx src/components/reports/ReportPage.test.tsx` → **4 dosya, 55/55 geçti.**

## Kontroller

| Soru | Cevap | Kanıt |
|---|---|---|
| `employmentEndDate` önceliği | **Doğru** | `??` ile önce bitiş tarihi (`convex/pdksBatches.ts:202`). Test 4-5. satırlar ters öncelikte kırılır (`convex/pdksLiveAvailability.test.ts:127-128`). |
| İki gün kuralı | **Doğru** | `endDate < addWorkDate(today,-2)` (takvim günü, `convex/lib/pdksWorkDay.ts:16`). `today=11-27` → `11-25` kalıyor, `11-24` eleniyor. |
| Aktif kişi / ziyaretçi elenir mi? | **Hayır** | Roster'dakiler `ids.has` ile önce çıkıyor (`:201`). Ziyaretçi `isVisitor !== true` ile bu kurala girmiyor (`:203`). Yeniden aktifleştirme üç yolda da `deactivatedAt`'i siliyor (`convex/employees.ts:551`, `convex/employeeTermination.ts:112,284`). |
| `deactivatedAt` biçimi | **Tarih anahtarı (YYYY-AA-GG, TR)** | Tek yazıcılar `trTodayKey()` (`convex/employeeTermination.ts:39`, `convex/employees.ts:550`); alan `e67adf51` ile geldi, eski ISO kayıt yok. `trDateKey("2026-11-24")` → UTC 00:00 + 3 sa → aynı gün; yani çeviri zararsız ama gereksiz. |
| Uyarı yalnız gerçekten unknown iken mi? | **Evet** | `availabilityUnknown = unknownDates === null` (`src/hooks/usePdksLiveTable.ts:72`): yükleniyor (`undefined`), hata (`Error`→`undefined`), skip durumlarında `false`. Snapshot yolu `live &&` ile kapalı (`src/hooks/usePdksSnapshot.ts:42`); sayfa ve rapor da ayrıca `live &&` kontrol ediyor (`src/pages/PDKSRecords.tsx:117`, `src/components/reports/ReportResults.tsx:38`). |
| Render döngüsü / yeni nesne | **Risk yok** | Yeni alan düz boolean; yeni state/effect/memo bağımlılığı yok. `dates` Set'i önceden de her render'da yeniden kuruluyordu ve `request()` argümanı `useStableQueries` ile değerden sabitleniyor (`usePdksLiveTable.ts:13-20,82`). |
| Testler davranışı ölçüyor mu? | **Büyük ölçüde evet** | Backend testi elemeyi iki yönde ölçüyor (eleme yoksa 1. satır, öncelik tersse 4-5. satır kırılır). Sayfa testi gerçek hook zinciriyle `null`→uyarı, `[]`→uyarı kalkıyor (`src/pages/PDKSRecords.render.test.tsx:88-98`). Snapshot testi geçmiş tarihte `live &&` korumasını ölçüyor (`src/hooks/usePdksSnapshot.live.test.ts:61-64`). |

## Engel

Yok.

## Düzeltilmeli

**391-D1. 6-D2 testi üretimde olmayan biçimi test ediyor; gerçek biçim test edilmiyor.**

1. Test satırları `deactivatedAt`'e tam ISO zaman damgası veriyor (`convex/pdksLiveAvailability.test.ts:123-128`); üretimde değer hep `"YYYY-AA-GG"` (yukarıdaki tablo).
2. `"UTC Nov 24 is Nov 25 in TR"` satırı (`:126`) var olmayan bir durumu koruyor; gerçek biçimdeki sınır (`"2026-11-24"` elenir, `"2026-11-25"` kalır) test edilmiyor.
3. `trDateKey` geçersiz dizgede `RangeError` atıyor (`convex/lib/trDate.ts:9`, `toISOString` on Invalid Date). `deactivatedAt` için `updatedAt`'teki gibi `Number.isFinite(Date.parse(...))` koruması yok (`convex/pdksBatches.ts:202` vs `:205`). Bozuk tek bir kayıt (dashboard elle düzenleme vb.) tüm canlı tabloyu hataya düşürür.
4. Öneri (en sade): `employedOn` ile aynı şekilde ham karşılaştır — `const endDate = employee.employmentEndDate ?? employee.deactivatedAt;` (`convex/lib/employment.ts:11-12` de ham kullanıyor). Test satırlarını `"2026-11-24"` / `"2026-11-25"` / `"2026-11-26"` tarih anahtarlarına çevir. Böylece hem atma riski hem tutarsızlık kalkar.

## Not

- **Gizli sekmede uyarı kayboluyor.** Sekme 30 sn gizli kalınca `args="skip"` → `availabilityUnknown=false`, ama önbellekteki canlı satırlar ve "Canlı" etiketi kalıyor (`usePdksLiveTable.ts:31,99`). Sekme dönünce sorgu yeniden gelir; etkisi kısa ve görünmeyen sekmede. Düzeltme gerekmez.
- **Roster değişince kısa titreme.** `todayAvailability` argümanında `roster` var (`usePdksLiveTable.ts:39`); roster değişince yeni sonuç gelene kadar `undefined` → uyarı bir an kalkıp geri gelir. Nadir; kabul edilebilir.
- **Metin tekrarı.** Uyarı dizesi iki bileşende ve iki testte kopya (`PDKSRecords.tsx:117`, `ReportResults.tsx:38`). İstenirse `src/lib/pdksErrors.ts` gibi ortak bir yerde sabit yapılabilir; zorunlu değil. Metin son kullanıcı için teknik ("kart taraması sınırı"); spec önerisiyle birebir, ürün kararı Emre'de.
- **Hook değişikliği kozmetik.** `usePdksLiveTable.ts:72-76` davranışı değiştirmiyor: `null` hâlâ hesaplamada boş küme gibi işleniyor (bilinçli: onaylı tarihlerle hesaplamaya devam + uyarı). `availabilityUnknown` önceden de `unknownResult === null` idi; `unknownDates === null` aynı sonucu verir. `usePdksSnapshot.ts:42`'deki `live &&` da `current` zaten skip'te `false` döndüğü için tip birliği dışında gereksiz. Sorun değil.
- **Karışık ağaç.** `git status`'ta `src/components/shifts/definitions/AddShiftDialog.tsx`, `mobile/ios/Podfile.lock`, `mobile/pubspec.yaml` bu işle ilgisiz; commit pathspec'inde 11 dosya ayrı tutulmalı.
