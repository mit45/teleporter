# Akış

Kamera önizlemesi üzerinde konuşma metnini kaydırarak YouTube videoları çekmek için Flutter uygulaması.

- Kalem simgesi: metin yaz ve cihazda sakla.
- Oynat/duraklat: metin akışını kontrol et; elle de kaydırabilirsin.
- Ayarlar: hız, yazı boyutu, zemin koyuluğu ve aynalama.
- Yeşil kayıt düğmesi: sesli video kaydı ile metin akışını başlat.
- Durdur: videoyu uygulamada sakla ve paylaşma ekranını aç.
- Kayıtlar: önceki videoları paylaş, Dosyalar'a veya desteklenen galeri uygulamasına aktar.

Metin videoya basılmaz. Videolar uygulamanın özel alanında tutulur; uygulamayı silmeden önce dışarı aktar.
Uygulama arka plana geçtiğinde kayıt durdurulur. Başka kamera uygulamalarının üzerinde kayan pencere değildir.

Android: `flutter pub get`, `flutter run` veya `flutter build apk --debug`.
iOS: macOS ve Xcode ile `flutter run`. Kamera ve mikrofon izinlerini ver.

Gerçek cihazda kamera, mikrofon, yön değiştirme, arka plana geçiş ve video paylaşımı denenmelidir.


Görsel kimlik: koyu yeşil zemin, limon yeşili kamera/metin simgesi. Android ve iOS uygulama adı: Akış.
İkon ve açılış kaynaklarını üretmek için: dart run tool/prepare_branding.dart, dart run flutter_launcher_icons, dart run flutter_native_splash:create.

