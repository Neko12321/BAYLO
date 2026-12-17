# BAYLO 0.6.0 · Android

## Önizleme

Uygulama doğrudan BAYLO oyun ekranında açılır. Mesaj bölümünde oyun bildirimleri, Keşfet bölümünde yerel 3D meydan ve oyun araması, Benim bölümünde profil ve ayarlar bulunur. Ses odaları, ZEGO bağımlılıkları ve mikrofon servisi bu sürümden çıkarıldı.

Yeni profilde bakiye, XP, seviye, tur ve rozet sayıları sıfırdır. Her tamamlanan tur 10 XP verir. Günlük görevlerin ödülleri Görev ekranından elle alınır. Profil resimleri için kullanılan altınlar yalnızca deneme puanıdır. Cihaz saati ve yerel depolama güvenilir sunucu verisi olarak kullanılamaz.

* Köstebek Kim ve Mikrofon Bende bir cihazda grup oyunlarıdır. Mikrofon Bende ses kaydetmez.
* Batak, koz maçalı 13 ellik tek dağıtımda üç bilgisayar oyuncusu ile oynanır.
* Bingo tek veya iki kartla aynı telefonda oynanır. TEK ve Çılgın Uçuş tek oyunculudur.
* En Popüler seçkisi sabittir. Çok Oynanan ve Son Oynananlar bu profildeki tur geçmişini kullanır.
* Özel mesaj, ajansta kayıt, çevrimiçi arkadaşlar, aile ve VIP üyeliği aktif değildir. Ödemeler kapalıdır.
* Sekiz basamaklı ID bu cihazdaki profili gösterir. Sunucu kimliği, yetki veya giriş anahtarı olarak kullanılmaz. Profil tercihleri ve anlar uygulama verileri ile birlikte silinir.

## Derleme

Flutter 3.29.3, JDK 17, Android SDK 36 ve Node.js 22 ile live_audio_room içinde çalıştırın.

```sh
node plaza/prepare.mjs
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test --reporter expanded
flutter build apk --debug --target-platform android-arm64
```

Meydan varlıklarının derlemeden önce indirilmesi gerekir. APK bunları çevrimdışı içerir. Testlerde BAYLO_RENDER=yes seçeneği ile 360 piksel genişliğinde ana sayfa ve profil görüntüleri üretilebilir. Yeni CI koşusunda oluşturulan hata ayıklama anahtarı önceki APK ile uyuşmayabilir. Önizlemede fiziksel cihaz testi ve yayın imzası ayrı adımlardır.

## Test hesabı altyapısını bağlama
1. Kullanıcı tarafından açılmış, ücretli özellikleri etkinleştirilmemiş ayrı Supabase test projesi kullan.
2. Authentication bölümünde e-posta ve şifre girişini, e-posta doğrulamasını etkinleştir.
3. Confirm signup ve Reset password e-posta şablonlarına doğrulama kodu için `{{ .Token }}` ekle. Kod temelli akışı test et. SMTP teslimatı, rate limit ve varsayılan e-posta gönderim kısıtlarını kontrol et. Herkese açık lansmandan önce uygun e-posta altyapısı gerekir.
4. SQL Editor üzerinden `supabase/migrations/202612140001_baylo_foundation.sql` dosyasını çalıştır. Bu test migration'ı bir kez uygula.
5. Uygulamayı test için aşağıdaki değerlerle derle (yalnızca HTTPS Supabase proje URL'si ve `sb_publishable_` ile başlayan herkese açık anahtar kabul edilir):
   `flutter build apk --debug --target-platform android-arm64 --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY`
6. Kayıt/doğrulama, giriş, hatalı şifre, kurtarma kodu, şifre değiştirme, profil, rapor ekleme ve çıkışı iki test hesabıyla dene. RLS ile başka hesapların özel verilerinin okunamadığını doğrula.
7. CI mevcut haliyle anahtarsız offline APK üretir. Gerçek proje bağlantısı kurulmadı. bu adımlar uygulanmadan gerçek kayıt çalışmaz.

