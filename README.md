# Trafik Var

İstanbul için sosyal trafik haritası, prototip. Derleme adımı yok, statik dosyalar.

- `index.html`: uygulamanın tamamı
- `istanbul.pmtiles`: harita (© OpenStreetMap katkıcıları, ODbL; Overture Maps Foundation)
- `cams.json`: kameralar `[sunucu, no, ad, boylam, enlem, kaynak]`. Yayınlar İstanbul Büyükşehir Belediyesi'ne aittir, uygulamanın İBB ile bağlantısı yoktur. İlk liste OpenTrafficCamMap'ten (MIT).
- `search.json`: arama dizini
- `maplibre-gl.*`, `pmtiles.js`: açık kaynak harita kütüphaneleri (BSD-3)
