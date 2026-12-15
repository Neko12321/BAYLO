# BAYLO Alpha 0.2 — Beyaz tema ve hesap altyapısı

## Mevcut önizleme
- Beyaz ana yüzeyler, mor vurgu rengi.
- Kayıt, giriş, şifre kurtarma ve e-posta kodu ekranları.
- Supabase yapılandırılmadığında gerçek hesap alanları devre dışıdır; demo kullanıcı adıyla yerel gezinti yapılabilir.
- Keşfet, odalar, oyunlar, mesajlar ve profil sekmeleri.
- Oda tasarım önizlemesi, yerel iki kişilik XOX, profil adı düzenleme.
- Gerçek mesajlaşma, canlı odalar, kullanıcı keşfi, hediyeler, ödemeler ve push bildirimleri kapalı.
- Oturumlar ve demo profil bilgileri uygulama belleğindedir; yeniden başlatınca tekrar giriş gerekir. Şifreler cihazda kaydedilmez.

## Test hesabı altyapısını bağlama
1. Kullanıcı tarafından açılmış, ücretli özellikleri etkinleştirilmemiş ayrı Supabase test projesi kullan.
2. Authentication bölümünde e-posta ve şifre girişini, e-posta doğrulamasını etkinleştir.
3. Confirm signup ve Reset password e-posta şablonlarına doğrulama kodu için `{{ .Token }}` ekle. Kod temelli akışı test et; SMTP teslimatı, rate limit ve varsayılan e-posta gönderim kısıtlarını kontrol et. Herkese açık lansmandan önce uygun e-posta altyapısı gerekir.
4. SQL Editor üzerinden `supabase/migrations/202612140001_baylo_foundation.sql` dosyasını çalıştır. Bu test migration'ı bir kez uygula.
5. Uygulamayı test için aşağıdaki değerlerle derle (yalnızca HTTPS Supabase proje URL'si ve `sb_publishable_` ile başlayan herkese açık anahtar kabul edilir):
   `flutter build apk --debug --target-platform android-arm64 --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY`
6. Kayıt/doğrulama, giriş, hatalı şifre, kurtarma kodu, şifre değiştirme, profil, rapor ekleme ve çıkışı iki test hesabıyla dene. RLS ile başka hesapların özel verilerinin okunamadığını doğrula.
7. CI mevcut haliyle anahtarsız offline APK üretir. Gerçek proje bağlantısı kurulmadı; bu adımlar uygulanmadan gerçek kayıt çalışmaz.

## Lansman öncesi gerekli
- Güvenli kalıcı oturum yönetimi, test edilmiş hesap silme, gizlilik ve kullanım koşulları, yaşa uygun güvenlik tasarımı.
- Gerçek rapor inceleme paneli, yetkilendirme, kullanıcı engelleme, kötüye kullanım önleme ve moderasyon süreçleri.
- ZEGOCLOUD için sunucu tarafından oluşturulan kısa ömürlü oda token'ları, doğrulanmış kullanıcı kimliği, oda yetkileri ve maliyet sınırları. AppSign / server secret APK veya depoya konulmamalıdır. Mevcut ses örneği kaynak kodda tutulur ancak çağrılmaz.
- Mesajlaşma, oyun eşleştirme, bildirim ve hediye altyapısı ayrı aşamalarda test edilmeli. Ödeme özelliği bu sürümde yok.
- Android cihaz testi, erişilebilirlik, güvenlik denetimi ve yayın onayı.

## Alpha 0.2.1
Hesap işlemleri ve rapor gönderimi artık resmî `supabase_flutter` SDK'sı üzerinden çalışır. Flutter 3.29/Dart 3.7 ile uyumlu sürüm hedeflenmiştir. Oturum kalıcılığı özellikle devre dışı tutulmuştur; gerçek Supabase projesiyle doğrulama ve cihaz testi gereklidir.

## Voice Alpha 0.3 — ZEGOCLOUD
Oyunlar kullanıcı menüsünden kaldırıldı. PlayAural dalı arşiv olarak korunur. Sesli oda testinde resmî ZEGOCLOUD UIKit doğrudan kullanılır. AppID ve kullanıcı ID’si için kendi projenin [ZEGO Token Assistant](https://www.zegocloud.com/docs/uikit/live-audio-room-kit-flutter/advanced-features/use-tokens-for-authentication) aracından kısa süreli token üret; her test cihazı için ayrı kullanıcı ID ve token kullan, aynı oda kodunu gir. AppSign veya ServerSecret uygulamaya girilmez. Bu yalnızca geliştirici testi içindir; herkese açık yayın için sunucuda kullanıcı ve oda yetkilendirmesi, token yenileme, engelleme ve raporlama zorunludur. Mikrofon kapalı başlar. Hazır oda ekranı SDK varsayılan tasarımını kullanır; beyaz uygulama kabuğu korunur.
