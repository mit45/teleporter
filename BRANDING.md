# Akış

Uygulama adı: **Akış**. Kamera karşısında konuşurken metnin doğal biçimde akmasını anlatır.

Ana renk: limon yeşili `#B8F56A`; zemin: koyu yeşil `#00160E`.

İkon: kamera çerçevesi, konuşma metni satırları ve oynatma işareti. Android/iOS simgeleri, açılış ekranı ve uygulama başlığı aynı görseli kullanır.

Orijinal görsel: `assets/branding/akis-icon.png`.
Türetilen boyutlar: `assets/branding/akis-header.png`, `assets/branding/akis-splash.png`.
Üretim: yerleşik image_gen aracı. Boyutlandırma ve platforma özgü kaynak üretimi proje araçlarıyla yapılır.

Kullanılan görsel üretim istemi:

> Use case: logo-brand. Asset type: production mobile app launcher icon for a Turkish teleprompter and camera app named Akış. Generate ONE square 1024x1024 icon image, edge-to-edge dark forest green background (#101A16), no rounded-square container or outer margin because the OS supplies masking. A beautifully precise, bold, minimal lime green (#B8F56A) camera-viewfinder symbol fused with three short horizontal flowing text lines and a small play triangle in negative space. Center the entire mark in the central 60% safe area, generous clean breathing room, readable at 48px. Premium contemporary creator-tool identity, flat vector-like crisp forms, optical balance, subtle smooth tonal green depth only in backdrop. No text, no letters, no gradients on the mark, no mockup, no device, no photograph, no watermark. Save the generated output for use in an actual Flutter app.

Yeniden üretim:

```sh
flutter pub get
dart run tool/prepare_branding.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

CI bu komutları APK derlemesinden önce çalıştırır.
