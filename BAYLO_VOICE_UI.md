# BAYLO sesli masa

Sohbet sekmesinden **Masa aç** düğmesine dokun. Masadaki davet kodunu yalnızca tanıdığın kişilere gönder. Diğer oyuncular **Kodla katıl** seçeneğiyle 12 karakterli kodu girer. Katılımcıyı kurucu onaylar. Her davet yeni ve geçici bir masaya aittir. Uygulama örnek odalar, hayalî dinleyiciler veya hazır kalabalıklar göstermez.

Mikrofon kapalı başlar. Mikrofonu açtığında Android izin ister. Arka plana geçince mikrofon kapanır. Başka birinin profiline dokunarak onu kendin için susturabilirsin. Kurucu bir oyuncuyu masadan çıkarabilir. Konuşmak veya yazışmak için oyun başlatmak gerekmez.

| Oyun | Oyuncu | Tur |
| --- | --- | --- |
| Çiz & Bil | 2–6 | Sırası gelen kişi çizer. Diğerleri mesaj alanına tahmin yazar. |
| Köstebek Kim | 3–6 | Her oyuncu kendi kelimesine bakar. İpuçlarından sonra herkes oy verir. |
| Batak | 4 | Her oyuncu kendi elini görür. Hedefini seçer ve 13 el oynar. Koz maçadır. |
| Mikrofon Bende | 2–6 | Sıradaki oyuncu verilen kelimeyle şarkı söyler. Diğerleri 1–5 yıldız verir. |
| Bingo | 2–6 | Oyuncular kendi kartlarında çıkan sayıları işaretler. İlk sırayı tamamlayan kazanır. |
| TEK | 2–6 | Altı tur boyunca farklı simgeye en hızlı dokunan puan alır. |

## Bağlantı ve sınırlar

Kurucu oyun seçer. Diğer oyuncular hazır olduğunda turu başlatır. Tur sırasında bir oyuncu çıkarsa tur iptal edilir. Masadan çıkınca tamamlanan turların XP’si cihazdaki profile yazılır. Kurucunun bağlantısı koparsa masa kapanır.

Android WebView yalnızca uygulamaya paketlenmiş oyun kodunu çalıştırır. PeerJS Cloud bağlantının kurulmasına yardımcı olur. Ses ve oyun verileri WebRTC bağlantılarından taşınır. Doğrudan bağlantıda IP adresleri diğer oyunculara görünebilir. Masada görünen ad ve avatar profilinden gelir. E-posta, şifre ve telefon numarası aktarılmaz. Ses kaydı tutulmaz. Son 24 sohbet satırı oturum belleğindedir. Bir katılımcının harici kayıt almasını uygulama engelleyemez.

Kurucunun cihazı turu yönetir ve gizli kartları dağıtır. Oyuncu uygulamaları yalnızca kendi oyun görünümünü alır. Kurucunun cihazı güvenilir varsayılır. Genel eşleştirme, kalıcı yasaklar ve ücretli rekabet için sunucu denetimi gerekir. Bazı ağlarda doğrudan bağlantı kurulamayabilir. Bu sürümde BAYLO’ya özel bir TURN sunucusu yoktur.

## İki telefonla kontrol

1. Farklı hesaplarla iki telefondan giriş yap. Önce aynı kablosuz ağda, sonra bir telefon mobil verideyken bağlantıyı dene.
2. Masayı aç ve ikinci telefondan kodu gir. Onaydan önce katılımcı ses almamalı. Reddetmeyi ve tekrar katılmayı dene.
3. İki tarafta mikrofonu aç. Kulaklıkla her iki yönü kontrol et. Arka plana alıp geri geldiğinde mikrofon kapalı kalmalı.
4. Çiz & Bil’i aç. İkinci ekranda kelime görünmemeli. Çizgileri ve doğru tahmin sonrası sıra değişimini kontrol et.
5. Oyunculardan birini çıkar ve ardından masayı kapat. Önceki kod ile girişin başarısız olduğunu kontrol et.

Otomatik tarayıcı testi yerel bir sinyalleşme sunucusu, iki ayrı Chrome oturumu ve sentetik mikrofonlar kullanır. Gerçek cihazlarda ses kalitesi ve operatörler arası bağlantı ayrıca sınanmalıdır.
