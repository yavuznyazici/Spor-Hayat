# Spor Hayat

Android öncelikli, Türkçe arayüzlü, çevrimdışı kişisel spor ve koşu takip uygulaması.

## Özellikler
- Kişisel profil: yaş, boy, kilo, hedef ve günlük adım bilgileri.
- Süresiz adaptif spor planı; ilk 90 gün başlangıç dönemi, 90. günden sonra da plan üretimi sürer.
- Koşu-yürüyüş interval zamanlayıcısı; normal ve alarm modları.
- Alarm modunda her interval sonunda ses/titreşim ve kullanıcı OK onayı olmadan sonraki sete geçmeme.
- Günlük hazırlık ve antrenman sonrası değerlendirme.
- Takvim, geçmiş, özet istatistikleri ve kilo kaydı.
- Günlük hatırlatma bildirimi (varsayılan 19:00).
- Yeşil uygulama ikonu ve Spor Hayat uygulama adı.
- Veriler cihazda tutulur; internet veya hesap gerekmez.

## Gereksinimler
- Flutter stable
- Android SDK 36
- Java 17

## Çalıştırma
```bash
flutter pub get
flutter run
```

## APK
```bash
flutter build apk --release
```
Çıktı: `build/app/outputs/flutter-apk/app-release.apk`

## GitHub Actions
`.github/workflows/build-apk.yml` dosyası push veya manuel çalıştırmada APK üretir ve artifact olarak yükler. Android platform klasörü CI sırasında `flutter create` ile oluşturulur; böylece proje temiz Flutter kaynak kodu üzerinden derlenir.

## Alarm ve bildirim izinleri
Android sürümüne bağlı olarak bildirim, alarm ve titreşim izinleri istenir. Pil optimizasyonu, üretici kısıtlamaları, sessiz mod ve Rahatsız Etmeyin ayarları alarm/bildirim davranışını etkileyebilir. Bu nedenle arka planda/ekran kilitliyken alarmın her cihazda kesin çalışacağı garanti edilmez. Gerçek cihazda test edilmelidir.

## Veri ve gizlilik
Profil, antrenman geçmişi ve ayarlar cihazın yerel depolamasında tutulur. Sunucuya veri gönderilmez. Ayarlar ekranından veriler JSON olarak dışa aktarılabilir.

## Test
```bash
flutter analyze
flutter test
```

## Uygulama ikonu
Yeşil ikon tasarımı `assets/spor_hayat_icon.png` dosyasındadır. Android launcher ikonu GitHub Actions derlemesinde `flutter_launcher_icons` ile otomatik oluşturulur. Uygulama etiketi de `Spor Hayat` olarak ayarlanır.
