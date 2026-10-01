# Bir Demet Şanssızlık 💐


**Bir Demet Şanssızlık**, Godot 4 ile yapılmış komik bir 2D roguelike-lite platform oyunu. Bugün büyük gün: sevgiline evlenme teklif edeceksin. Pijamayla uyanıyorsun; önce takım elbise, sonra tektaş yüzük, en son çiçek alıp gün batımında onun kapısına varman gerek. Ama evren başka planlar yapmış: düşen piyanolar, saldırgan kazlar, indirim kalabalıkları, güvenlik lazerleri ve kişisel bir yıldırım bulutu seni bekliyor.

## Hikâye

Yatak Odası → Apartman → Sokak → **Giyim Mağazası** (kabinde takım elbiseyi giy) → Semt Pazarı → Park → **Kuyumcu** (tektaşı al) → Metro → **Çiçekçi** (buketi al) → Köprü → Son Viraj → **gün batımında evlenme teklifi**

Hikâye bölümleri arasında her zaman yolculuk bölümleri vardır. Ekranın sağ üstünde takım elbise, yüzük ve buketten hangilerinin sende olduğu görünür.

## Özellikler

- **11 bölüm**, her denemede tehlike havuzundan rastgele seçilen tehlikeler
- **45 farklı ölüm**: her biri kendi komik açıklaması ve ipucuyla. Hepsini **Ölüm Albümü**'nde topla
- **Tılsımlar:** bölüm aralarında kask, kaymaz çorap, köpek bisküvisi, nazar boncuğu gibi tılsımlardan birini seç
- **Açılımlar:** albümde farklı ölüm topladıkça yeni tılsımlar (Sigorta Poliçesi, Süper Pelerin, Uğurlu Para) ve **Gardırop**'ta yeni pijama/takım elbiseler açılır
- **Süre sayacı ve rekorlar:** tur süresi, bölüm süreleri ve en iyi süreler kaydedilir
- **İki oyun modu:**
  - **Normal:** 3 canla başla, her bölüm sonunda +1 can (en fazla 5). Canın biterse yolculuk baştan başlar
  - **Tek Can:** tek bir ölüm ve her şey baştan. Sadece gerçek şanssızlar için
- **Affedici kontroller:** coyote time ve zıplama tamponu, ani tehlikelerde erken uyarılar, ilk kez karşılaşılan tehlikelerde öğretici ipuçları
- **Hızlı tekrar:** daha önce gördüğün bir ölümde kısa kart çıkar, R ile anında yeniden başlarsın
- **Duraklatma menüsü ve ayarlar:** müzik/efekt sesi, tam ekran (F11), ekran sarsıntısı, kol titreşimi
- **Kol desteği ve tuş atama:** PS5 DualSense, PS4 ve Xbox kolları; klavye ve kol tuşları ayarlardan değiştirilebilir
- **Her bölüme özel müzik**
- **Sıfır dış dosya:** tüm grafikler, sesler ve müzik GDScript ile kodla üretilir

## Kontroller

| Klavye | PS5 / PS4 kolu | Eylem |
| --- | --- | --- |
| ← → / A D | Sol çubuk / Yön tuşları | Yürü |
| Boşluk / W / ↑ | ✕ | Zıpla (basılı tut: daha yüksek) |
| ↓ / S | Yön ↓ / Sol çubuk aşağı | Eğil |
| R | △ | Tekrar dene |
| Esc | Options | Duraklat |
| F11 | | Tam ekran |

Xbox ve diğer kollar da çalışır. **Ayarlar → Kontroller** ekranından her eylem için iki klavye tuşu ve bir kol düğmesi değiştirilebilir. Kolda ölüm ve darbelerde titreşim vardır (ayarlardan kapatılabilir). Ekrandaki tuş ipuçları son kullandığın aygıta göre değişir.

## Çalıştırma

1. [Godot 4.7](https://godotengine.org/download) kur.
2. Bu repoyu klonla:
   ```bash
   git clone https://github.com/Ibrahim-Taskiran/bir-demet-sanssizlik.git
   ```
3. Godot'ta `project.godot` dosyasını aç ve **F5** ile çalıştır. Windows'ta `Oyna.bat` dosyası da oyunu doğrudan başlatır.

## Proje yapısı

```
scenes/main.tscn          Giriş sahnesi
scripts/game.gd           Oyun durumu, bölümler, ölümler, tılsımlar, kayıt
scripts/stage.gd          Bölüm kurulumu, kamera, ölüm akışı
scripts/player.gd         Oyuncu hareketi ve ölüm animasyonları
scripts/bg.gd, sky.gd     Bölüm arka planları
scripts/hazards/*.gd      Tehlikeler (düşen nesneler, koşan hayvanlar, tuzaklar...)
scripts/art.gd, sfx.gd    Kodla çizim ve kodla ses/müzik üretimi
scripts/title.gd, hud.gd, death_screen.gd, charm_select.gd, album.gd, wardrobe.gd, ending.gd   Ekranlar
scripts/pause_menu.gd, settings.gd   Duraklatma ve ayarlar
```

## Test

Headless otomatik test (oyuncu kendi kendine yürür):

```bash
godot --headless --path . -- --auto --shot=stage3@8
```

`--shot=` için şu değerler kullanılabilir: `stage0`–`stage10`, `title`, `charm`, `album`, `wardrobe`, `pause`, `settings`, `controls`, `ending`, `death`, `gameover`. `--kinds=karpuz,kasa` belirli tehlikeleri zorlar, `--god` oyuncuyu ölümsüz yapar. `--headless` olmadan çalıştırınca ekran görüntüsü kullanıcı veri klasörüne kaydedilir (`--position -6000,-6000` pencereyi ekran dışında açar).
