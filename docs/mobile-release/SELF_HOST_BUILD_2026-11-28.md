# Self-host mobil build — 2026-11-28 (#396, seçenek A: yalnız derle)

- [x] Mağaza durumu salt okuma API ile okundu (hiçbir şey yüklenmedi / değişmedi)
- [x] Kapılar: analyze 0, test 835/835, preflight config/sources/toolchain/android-signing
- [x] Android AAB 1.0.5 (versionCode 3) imzalı + doğrulandı
- [x] iOS IPA 1.0.5 (3) App Store dağıtım imzalı + doğrulandı
- [x] Binary içerik kontrolü: api.ngsplus.app VAR, notable-tern-4 YOK
- [x] Build receipt'leri yazıldı
- [ ] Mağazaya yükleme / incelemeye gönderme — YAPILMADI (Emre kararı: dağıtım yolu + Play hesabı)

## Sürüm

`mobile/pubspec.yaml`: `1.0.4+1` → `1.0.5+3` (commit'siz). iOS son prerelease 1.0.4 (build 1, süresi dolmuş);
Play'de paket yok → 1.0.5+3 iki mağazada da monoton.

## Dart define'lar

`APP_ENV=production`, `CONVEX_URL=https://api.ngsplus.app`, `CONVEX_ALLOWED_HOST=api.ngsplus.app`,
`CONVEX_UPLOAD_ALLOWED_HOSTS=site.ngsplus.app`, `APP_VERSION=1.0.5`, `BUILD_NUMBER=3`, `NGS_FLUTTER_VERSION=3.47.2`.
`scripts/build_mobile.sh` `CONVEX_UPLOAD_ALLOWED_HOSTS` geçirmediği için script değiştirilmeden aynı adımlar elle koşuldu
(preflight → flutter build → preflight artifact). config preflight backendHostSha256 `7fc81952…a258f6`.

## Artifact'lar

| Platform | Dosya | SHA-256 | Doğrulama |
| --- | --- | --- | --- |
| Android | `mobile/build/app/outputs/bundle/release/app-release.aab` (65.8 MB) | `23e6cf68d31c0609b15d1c404ec4b16fb6e790887f139567d9ab0f23a6ac0caf` | `android-aab`: signed-verified (upload cert 2089E866…1AC0), elf16k, zip16k geçti; manifest `com.ngsplus.app.ngsplusapp` vc 3 / 1.0.5 |
| iOS | `mobile/build/ios/ipa/NGS Plus.ipa` | `f9b1157afbde86aceee5f7e6a555cc980f617a237bd2651f7c2ce02ecd2a89f6` | `ios-archive` + `ios-ipa`: dağıtım imzası, profil, entitlements (team T9QCW8Q2C3, get-task-allow=false) geçti; Info.plist 1.0.5 / 3 |

Receipt'ler: `mobile/build/release-evidence/android-release.json`, `ios-archive.json` (revision 4fab3b43, sourceDirty=true:
pubspec + Podfile.lock). Semboller: `mobile/build/symbols/android/` (arm, arm64, x64), `mobile/build/symbols/ios/`,
arşiv `mobile/build/ios/archive/Runner.xcarchive` (dSYM dahil) — bir sonraki build'den önce kasaya alınmalı.

Binary string kontrolü (`strings -a`): Android `libapp.so` (3 ABI) ve iOS `App.framework/App` içinde
`https://api.ngsplus.app` + `site.ngsplus.app` var, `notable-tern-4` 0. Kalan `.convex.cloud`/`.convex.site` metinleri
`lib/repositories/request_repository.dart:48` içindeki host türetme kuralı, adres değil.

iOS imzası: Mac'te Apple Distribution sertifikası yok → `flutter build ios --config-only` (obfuscate + split-debug-info) +
`xcodebuild archive/-exportArchive -allowProvisioningUpdates` ASC API anahtarıyla bulut imza; ExportOptions
`destination=export` (YÜKLEMEZ).

## Mağaza durumu (2026-11-28, salt okuma)

- **iOS (ASC app 6746508425, com.ngsplus.app):** hiç yayınlanmamış. Tek App Store sürümü `1.0` PREPARE_FOR_SUBMISSION
  (2025-05), `releaseType=AFTER_APPROVAL` (göndermeden önce MANUAL yapılmalı), tr+en açıklama boş, build bağlı değil,
  inceleme bilgisinde eski demo hesap. İlk gönderim için açıklama, ekran görüntüleri, gizlilik etiketi/URL ve çalışan demo hesap gerekir
  (taslak `docs/mobile-release/store-listing.md`).
- **Android:** elimdeki Play servis hesabı (Pafta) `com.ngsplus.app.ngsplusapp` ve `com.ngsplus.app` için "Package not found".
  Uygulama Play Console'da yok ya da bu hesabın erişimi yok; yeni uygulamanın ilk AAB'si Console'dan yüklenir.

## Açık sorunlar

1. `mobile/ios/Podfile.lock` güncellendi (commit'siz): `file_picker` (d66aaa28 ile eklenmiş) ve bağımlılıkları
   (DKImagePickerController/PhotoGallery, DKPhotoGallery, SDWebImage, SwiftyGif) eski lock'ta yoktu; `pod install` ekledi.
   Gözden geçirilip commit'lenmeli.
2. `file_picker` PhotoGallery pod'u Photos API'sine bağlanıyor; Info.plist'te `NSPhotoLibraryUsageDescription` yok
   (preflight kuralı). ASC yüklemesinde ITMS-90683 "missing purpose string" uyarısı/reddi gelebilir — yüklemeden önce kontrol edilmeli.
3. `scripts/build_mobile.sh` `CONVEX_UPLOAD_ALLOWED_HOSTS` geçirmiyor; script'le yapılan build'de mobil talep eki yüklemesi
   site.ngsplus.app'e reddedilir.
4. Fiziksel cihaz testi yapılmadı (api.ngsplus.app'e giriş/QR/kapı).

## Geçiş gecesi (B12) — mağaza yolu netleşince

- iOS: IPA yükle → sürümü 1.0.5'e çevir, `releaseType=MANUAL`, build bağla, metadata → incelemeye gönder;
  onaydan sonra B12'de "Release This Version".
- Android: Play'de uygulama/hesap netleşince AAB'yi production'a yükle, Managed publishing AÇIK, incelemeye gönder;
  onaydan sonra B12'de "Publish changes".
