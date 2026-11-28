# Sahadaki mobil kurulumlar — 2026-11-28 (#396, salt okuma)

**Sonuç:** Sahada müşteri firmasında mobil kullanıcı yok. Canlıda (Convex Cloud `notable-tern-4`) mobil giriş yapan
4 hesabın hepsi NGS içi (1 test hesabı, Emre, 2 NGS personeli). Mağazadan kurulum yok; kurulumlar elden (debug imzalı
test APK + Xcode/`flutter install` ile geliştirici iPhone'u). Geçiş gecesi mağaza beklemeden yeni APK + iPhone yeniden
kurulumu yeterli.

Kaynak: `npx convex data` (salt okuma; employeeSessions, employeeAuth, mobileAccessOperations, employees, projects,
leaves, attendanceCorrections), ASC API (GET), `~/Downloads` paketleri, mobil handoff'ları. Kişisel veri yazılmadı;
firma kimliği yerine firma A/B/C.

## 1. Canlıda mobil kullanan var mı?

| Hesap | Firma | Tür | Son giriş (TR) | Mobil iz |
| --- | --- | --- | --- | --- |
| H1 | firma C (Emre'nin "emre" projesi) | Emre (ngsteknoloji) | 2026-11-05 11:18 | 3 oturum (10-20, 11-05 ×2) |
| H2 | firma C | test hesabı (ngsplus.app) | 2026-10-23 10:12 | 3 oturum, 3 mobil ziyaretçi kaydı (10-22) |
| H3 | firma B (NGS) | NGS personeli | 2026-10-21 11:55 | 1 oturum; **4 kapı açma 2026-11-04 11:31-11:33 (hik_gateway, hepsi confirmed)** |
| H4 | firma B (NGS) | NGS personeli | 2026-10-21 11:23 | oturum yok (süresi dolmuş/silinmiş) |

- Müşteri projeleri (ANKA INTERCOM, IDE Smart): Ekim sonrası mobil giriş **yok**. Mayıs-Haziran 2026'dan 6 eski
  `employeeAuth` girişi var (firma C + projesi silinmiş 2 hesap), hepsi Haziran 20'den eski.
- İzin/düzeltme talebi: 0 kayıt. Mobil kapı açma toplam 4 (yalnız H3).
- Platform/sürüm DB'de tutulmuyor (`employeeSessions`'ta appVersion/platform alanı yok; `lastUsedAt` yalnız oturum
  açılışında yazılıyor, `convex/employeeAuth.ts:314` → "son kullanım" kanıtı değil). Aşağıdaki platform eşleşmesi çıkarımdır.

## 2. Nasıl kurulmuş?

- **Android — elden test APK (en olası, H3/H4):** `~/Downloads/NGSPlus-1.0.4-arm64-test-20261021.apk` 2026-10-21 11:49-11:52'de
  üretilmiş; H4 11:23 ve H3 11:55'te ilk kez giriş yapmış. 10-22 sürümü de var. İkisi de 1.0.4, profile/test derlemesi,
  **Android debug sertifikası** ile imzalı (SHA-256 `6cf71638…`, upload anahtarı `2089e866…` DEĞİL) ve içlerinde
  `notable-tern-4` gömülü (`api.ngsplus.app` yok).
- **iOS — geliştirici kurulumu (H1):** handoff'a göre Emre'nin iPhone 13'üne `flutter install --release` ile kurulmuş
  (Apple Development profili, TestFlight değil); eski sürüm 0022ce02 civarı, `notable-tern-4`'e bağlı.
- **TestFlight:** yalnız dahili "NGS" grubu, 7 testçi (5 INSTALLED, 2 INVITED), dış grup/public link yok. 6 build'in
  **hepsinin süresi dolmuş** (son bitiş 2026-08-04) → TestFlight'tan kurulan kopyalar açılmıyor; Ağustos sonrası kullanım TestFlight'tan olamaz.
- **Yok:** App Store yayını, Play Console uygulaması (servis hesabıyla "Package not found"), web'de/repoda indirme linki
  (src/public'te APK/TestFlight/Play/App Store linki yok), GitHub Releases/Firebase App Distribution/Diawi izi
  (`.github/workflows/mobile.yml` yalnız evidence artifact'ı yükler, yayın yok), PWA.

## 3. Geçişten sonra nasıl yeni sürüme geçerler?

Eski kurulumlar `notable-tern-4`'e gömülü olduğundan geçişten sonra Cloud'a (prova/donmuş veri) bağlanmaya devam eder;
mağaza güncellemesi bunlara ulaşmaz (mağazadan kurulmadılar). Önerilen yol (yalnız 3-4 iç cihaz):

1. **Android (H3/H4 telefonları):** `api.ngsplus.app` define'lı yeni APK elden verilir.
   - Yerinde güncelleme için aynı **debug imzalı** profile/test APK (`flutter build apk --profile` + 4 define) — kaldırmadan kurulur.
   - Ya da upload imzalı release APK: imza farklı olduğu için **önce eski uygulama kaldırılır**, sonra kurulur.
   - İki durumda da yeniden giriş gerekebilir (oturum token'ı self-host'a taşınmadıysa).
2. **iOS (Emre'nin iPhone'u):** Mac'e bağlayıp aynı `flutter install --release` ile `api.ngsplus.app` define'lı yeniden kurulum
   (eski uygulamayı silip oturumu kapatır).
3. **Test hesabı (H2):** simülatör/emülatör; yeniden derleme yeterli.
4. Mağaza (#396 IPA/AAB 1.0.5+3) sahadaki kullanıcıyı etkilemez; mağaza yayını geçişe bağlı değil, kendi takvimiyle ilerleyebilir.

## Açık

- Platform/sürüm telemetrisi yok: hangi hesabın hangi cihazda olduğu kesin değil (eşleşme zaman damgasından).
- H3/H4 cihazlarının hâlâ kurulu olup olmadığı bilinmiyor; Emre'nin NGS personeline sorması gerekir.
- Self-host veri taşımasında `employeeSessions` taşınırsa eski oturumlar yeni build'de de geçerli kalır; taşınmazsa herkes yeniden giriş yapar.
