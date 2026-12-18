# BAYLO 0.8.0 · Android

## İlk giriş

Uygulama önce Giriş Yap ve Kayıt Ol seçeneklerini gösterir. Yapılandırmasız APK’da e-posta ve şifreyle oluşturulan profil bu cihazda çalışır. E-posta sahipliği doğrulanmaz. Ayrı bir şifre kullanın. Cihazda parola yerine rastgele tuzla üretilmiş PBKDF2 çıktısı tutulur. Uygulamayı veya verilerini silmek cihaz profilini ve oyun geçmişini siler. Bulut bağlantısı açıldığında yeni bir bulut hesabı kullanılır. Yerel hesap otomatik aktarılmaz.

Yeni profilde altın, XP, seviye ve rozet sayıları sıfırdır. Tamamlanan her oyun 10 XP verir. Günlük ödüller Görev ekranından alınır. Puanların parasal değeri yoktur. Profil, anılar, sekiz basamaklı yerel ID ve ödüller sunucuya eşitlenmez.

**Sohbet** sekmesi altı kişiye kadar davetli sesli masaları açar. Ayrıntılar ve iki telefonla test adımları [sesli masa kılavuzunda](BAYLO_VOICE_UI.md) bulunur. Oyunlar sekmesinde cihazda oynama ve sesli masa seçenekleri ayrı sunulur. Çılgın Uçuş tek kişiliktir. Çiz & Bil, Sohbet sekmesindedir.

Mesaj sekmesinde yerel oyun ve görev bildirimleri bulunur. Keşfet sekmesinde arama ve 3D meydan vardır. Özel mesaj, sunucuya rapor gönderimi, aile üyeliği, ajans, VIP ödeme ve çevrimiçi arkadaş listesi bu yapılandırmada kapalıdır.

## 0.8.0 masa oyunları

101 Okey, Klasik Okey ve Ludo 2–4, Satranç 2 kişiyle oynanır. İki Okey türünde de dört koltuk doluyken **Eşli oyna** seçeneği açılır. İlk ve üçüncü koltuk A, ikinci ve dördüncü koltuk B takımındadır. Okey masaları tek el üzerinden sonuçlanır. Okey’de taşları sıralamak için **Seri diz** veya **Çift diz** seçilir. 101'de seçilen düzene göre uygun perler otomatik hesaplanır. Bir taşı seçip **Taş at** düğmesine basarak sıra devredilir.

**Sesli masada oyna** ile açılan yeni masaya arkadaşlar **Kodla katıl** ile girer. Tüm telefonlarda bu oyunları destekleyen sürüm gerekir. Masa sahibi isteği kabul eder ve boş koltuklara isterse bot ekler. Her oyuncu hazır olduğunda oyun başlayabilir. Botlar dinlemez, mikrofona erişmez. **Botlarla oyna** ile çevrimdışı el doğrudan başlar. Oyun içindeki soru işaretinden masaya dönülebilir.

Kurallar masa sahibinin telefonunda çalışır. Diğer oyunculara yalnızca kendi elleri ve açık oyun bilgileri gönderilir. Masa sahibi cihazının belleğinde tüm durum vardır. Sistem güvenilen arkadaşlarla küçük masalar içindir. Herkese açık eşleştirme ve kalıcı oyun sunucusu yoktur. Oyuncu ayrılırsa el iptal olur. İnternet üzerinden bağlantı bazı ağlarda kurulamayabilir.

## Derleme

Flutter 3.29.3, JDK 17, Android SDK 36 ve Node.js 22 ile proje kökünden çalıştırın.

```sh
cd live_audio_room
node plaza/prepare.mjs
node party/prepare.cjs
node --test party/table.test.cjs
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
BAYLO_RENDER=yes flutter test --reporter expanded
flutter build apk --debug --target-platform android-arm64
```

Meydan ve sesli masa dosyaları derleme sırasında paketlenir. Önizleme görüntüleri build/screens dizinine yazılır. Ağ testi için Chrome veya Chromium bulunan bir Linux ortamında aşağıdaki komutlar iki ayrı tarayıcı oturumunda çift yönlü ses paketlerini ve bir çizim turunu sınar.

```sh
BAYLO_BROWSER_TEST=1 node party/prepare.cjs
node party/browser.test.cjs
```

## Firebase ile ücretsiz Google ve e-posta bağlantısı

1. [Firebase konsolunda](https://console.firebase.google.com/) proje sahibi hesabıyla Spark planında bir proje oluşturun. Faturalandırma eklemeyin.
2. Android uygulamasını `com.baylo.social` paket adıyla kaydedin. Aynı test anahtarını koruyun. Yerel anahtar için `live_audio_room/android` dizininde `./gradlew signingReport` komutundan debug SHA-1 ve SHA-256 değerlerini alın. Proje ayarlarında Android uygulamasına ekleyin.
3. Authentication menüsünde E-posta/Şifre ve Google sağlayıcılarını etkinleştirin. Gerekirse Google destek adresini hesap sahibinin seçtiği adresle ayarlayın. Oturum açma ayarlarında SMS sağlayıcısını kapalı bırakın.
4. Google’ı açtıktan sonra güncel Android istemci dosyasını indirip `live_audio_room/android/app/google-services.json` konumuna koyun. Web OAuth istemcisi bulunmalıdır. Gradle buradan `default_web_client_id` kaynağını üretir. Uygulama, Credential Manager ile aldığı Google kimlik belirtecini Firebase’e iletir.
5. GitHub Actions için istemci JSON içeriğini `BAYLO_GOOGLE_SERVICES_JSON` adlı Actions sırrına kaydedin. Tutarlı bir debug imzası için yalnızca testlere ayrılmış, Android standart debug biçimindeki anahtar deposunun Base64 içeriği `BAYLO_DEBUG_KEYSTORE_BASE64` adıyla saklanabilir. Yayın anahtarı, hizmet hesabı, OAuth istemci gizli anahtarı ve parolalar uygulamaya veya depoya konmamalıdır.
6. Yeniden derleyin. Kayıt, e-posta doğrulama bağlantısı, giriş, sıfırlama, Google hesap seçimi, iptal ve çıkışı test edin. SHA ve paket bilgileri APK’yı imzalayan gerçek anahtarla aynı olmalıdır. Geçici bir CI anahtarıyla üretilen APK, başka bir anahtarla imzalanan sürümün üstüne yüklenemez.

[Google girişi](https://firebase.google.com/docs/auth/android/google-signin) · [E-posta girişi](https://firebase.google.com/docs/auth/android/password-auth)

## Yerel imzayla önizleme hazırlama

Herkese açık derleme ortamına proje ayarlarını vermek istemiyorsanız 0.7.2 ve sonrasında kendi imzalama ortamınızda Android istemcisini ekleyebilirsiniz. Bu yöntem için CI’da Firebase dosyası kullanılmamış olmalıdır. Standart Gradle kaynakları varsa uygulama bunlara öncelik verir. Her APK’nın içine giren istemci tanımlayıcılarının APK üzerinden okunabileceğini unutmayın. Bu dosyada sunucu anahtarları bulunmamalıdır.

1. Yalnızca test için ayırdığınız PKCS12 dosyasını `preview.p12`, parolayı `preview.pass` adıyla depo dışında, yalnızca size açık bir dizinde tutun. Test anahtarının takma adı `androiddebugkey` olmalıdır. Güncelleme yapabilmek için aynı anahtarı koruyun.
2. Android uygulamasına bu sertifikanın SHA-1 ve SHA-256 bilgilerini ekleyin. Google giriş sağlayıcısını etkinleştirdikten sonra güncel Android istemci dosyasını indirin.
3. Android Preview iş akışından `BAYLO-alpha-debug` ile `BAYLO-apksig` arşivlerini çıkarın. Android imza kitaplığı Google Maven paketidir. Aşağıdaki komutu proje kökünden Python 3 ve JDK 17 veya daha yeni bir sürümle çalıştırın. Değişkenler kendi dizinlerinizi göstermelidir.

```sh
python3 tools/sign_preview.py "$BUILD/app-debug.apk" "$PRIVATE/google-services.json" \
  "$OUT/BAYLO-0.8.0-12-debug.apk" --jar "$BUILD/apksig.jar" --signing-dir "$PRIVATE"
```

Araç Android paket adını, sertifika parmak izini ve OAuth istemcisini kontrol eder. Ardından yalnızca gerekli istemci alanlarını imzalı uygulama varlıklarına ekler ve Android v2 ve v3 imzalarını doğrular. Uygulama, dış depolamadan veya URL üzerinden hesap yapılandırması almaz. Google etkinleştirilmeyecekse `--email-only` seçeneğiyle yalnızca Firebase e-posta girişi kullanılabilir. Uygulama bu işlem sırasında kullanıcı kaydı oluşturmaz, SMS göndermez ve herhangi bir sağlayıcı açmaz.

## Telefon numarasıyla doğrulama

Spark yapılandırmasında SMS gönderimi kapalıdır. Uygulama örnek bir kodu kabul etmez. Android bağlantısı numarayı ülke koduyla alır, sağlayıcıdan bir doğrulama oturumu bekler ve altı basamaklı kodu o oturumla doğrular. Yeniden gönderme için 60 saniye beklenir. Android’in anında doğrulaması da desteklenir.

Gerçek SMS için Firebase Blaze gerekir. [Google Identity Platform fiyatlarında](https://cloud.google.com/identity-platform/pricing) günlük ilk 10 SMS için ücret alınmaması, faturalandırma gereğini kaldırmaz. Ücretli kullanıma karar verilmeden gerçek SMS açılmamalıdır. Telefon sağlayıcısı, bölge kısıtları, Play Integrity, SHA parmak izleri ve kullanım kotaları ayrıca yapılandırılır. `BAYLO_ENABLE_BILLED_SMS` derleme değişkeni varsayılan olarak kapalıdır. İstemci bayrağı bir maliyet kontrolü sağlamaz. Projede telefon sağlayıcısını da kapalı tutun.

[Telefon doğrulama](https://firebase.google.com/docs/auth/android/phone-auth) · [Kotalar](https://firebase.google.com/docs/auth/limits)

## Önceki Supabase seçeneği

Firebase dosyası sağlanmazsa önceki Supabase e-posta yapılandırması da kullanılabilir. E-posta doğrulaması açık bir projede kayıt ve kurtarma şablonlarına `{{ .Token }}` alanını ekleyin. Mevcut `supabase/migrations/202612140001_baylo_foundation.sql` geçişini ayrı test projesinde uygulayın. `SUPABASE_URL` ve `SUPABASE_PUBLISHABLE_KEY` değerlerini Flutter derlemesine dart-define ile verin. URL HTTPS, anahtar yayımlanabilir türde olmalıdır. Bu yapılandırma Google veya SMS sağlayıcılarını açmaz.
