# Trafik Var

İstanbul için sosyal trafik haritası, prototip. Derleme adımı yok, statik dosyalar.

- `index.html`: uygulamanın tamamı
- `istanbul.pmtiles`: harita (© OpenStreetMap katkıcıları, ODbL; Overture Maps Foundation)
- `cams.json`: kameralar `[sunucu, no, ad, boylam, enlem, kaynak]`. Yayınlar İstanbul Büyükşehir Belediyesi'ne aittir, uygulamanın İBB ile bağlantısı yoktur. İlk liste OpenTrafficCamMap'ten (MIT).
- `search.json`: arama dizini
- `manifest.webmanifest`, `ikon-*.png`: ana ekrana ekleme. Yönetici araçları (kamera testi, Google haritası) adresin sonuna `#ayar` yazınca Profil ekranında çıkar.
- `supabase.sql`: ortak mesajların tabloları ve güvenlik kuralları
- `hls.min.js`: hls.js video oynatıcı (Apache-2.0)
- `maplibre-gl.*`, `pmtiles.js`: açık kaynak harita kütüphaneleri (BSD-3)
