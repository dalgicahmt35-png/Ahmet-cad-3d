# AtölyeCAD

Android odaklı, dokunmatik arayüze sahip mekanik 3D modelleme uygulaması prototipi.

## İlk prototipte
- 3D çalışma alanı ve dokunmatik kamera döndürme
- Milimetre tabanlı parametrik ölçü alanları
- Dikdörtgen ve daire eskizi önizlemesi
- Extrude ile temel katı oluşturma
- CSG tabanlı delik kesme önizlemesi
- Örnek profil üzerinden 360° Revolve mesh oluşturma
- Doğrusal (Linear Pattern) çoğaltma
- Dairesel (Circular Pattern) çoğaltma
- Mirror kopyalama
- Fillet ve Chamfer için parametre arayüzü

## Önemli teknik sınır
Bu sürüm erken aşama CAD prototipidir; profesyonel parametrik B-Rep katı modelleme motoru değildir. Fillet/Chamfer, genel amaçlı yüzey seçimi, gerçek sketch constraint sistemi, hassas Boolean operasyonları ve STEP/IGES/STL dışa aktarımı henüz tamamlanmış değildir. Bu özellikler için Open CASCADE tabanlı bir geometri çekirdeği entegrasyonu gerekir. Uygulama üretim çizimi veya imalat doğrulaması için kullanılmamalıdır.

## Android APK
`main` dalına her push sonrasında GitHub Actions, Godot 4.3 kullanarak Android debug APK üretmeyi dener. APK, başarılı iş akışının Artifacts bölümünde `AtolyeCAD-Android-debug` adıyla sunulur.

## Projeyi açma
Godot 4.3 ile `project.godot` dosyasını açın.
