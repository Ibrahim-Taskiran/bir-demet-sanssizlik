<h1 align="center">Bir Demet Şanssızlık</h1>

<p align="center">
  🇹🇷 <b>Türkçe</b> · 🇬🇧 <a href="README.en.md">English</a>
</p>

<p align="center"><i>Evlenme teklif etmek hiç bu kadar ölümcül olmamıştı.</i></p>

<p align="center">
  <img src="assets/menu/ana_menu.jpg" width="800" alt="Gün batımında İstanbul manzarası önünde el ele tutuşan iki robot">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.7">
  <img src="https://img.shields.io/badge/Dil-GDScript-355570" alt="Dil: GDScript">
  <img src="https://img.shields.io/badge/T%C3%BCr-2D%20platform%20%2F%20roguelite-E0564A" alt="Tür: 2D platform, roguelite">
</p>

**Bir Demet Şanssızlık**, Godot 4 ile geliştirilmiş, İstanbul'da geçen komik bir 2D platform / roguelite oyunudur. Sen Evren Robotik'in 7. modelisin ve bugün büyük gün: sevgiline gün batımında evlenme teklif edeceksin. Pijamayla uyanıyorsun ve akşama kadar takım elbiseyi, tektaş yüzüğü ve çiçek buketini toplaman gerekiyor. Ama evren başka planlar yapmış: düşen piyanolar, saldırgan kazlar, indirim kalabalıkları, güvenlik lazerleri ve sadece senin tepende dolaşan bir yıldırım bulutu.

| | |
| --- | --- |
| **Tür** | 2D platform, roguelite, komedi |
| **Motor** | Godot 4.7 (GDScript, Compatibility renderer) |
| **Platform** | Masaüstü |
| **Dil** | Türkçe |
| **Kontrol** | Klavye ve oyun kolu (PlayStation, Xbox ve diğerleri) |

---

## İçindekiler

- [Ekran görüntüleri](#ekran-görüntüleri)
- [Hikâye](#hikâye)
- [Öne çıkanlar](#öne-çıkanlar)
- [Oynanış](#oynanış)
- [Final: Evren'e karşı](#final-evrene-karşı)
- [Kontroller](#kontroller)
- [Kurulum ve çalıştırma](#kurulum-ve-çalıştırma)
- [Teknik yapı](#teknik-yapı)
- [Test](#test)
- [Geliştirici araçları](#geliştirici-araçları)
- [Görseller, yazı tipleri ve lisanslar](#görseller-yazı-tipleri-ve-lisanslar)

---

## Ekran görüntüleri

| | |
| --- | --- |
| ![Sokak bölümü: apartmanların önünde zıplayan robot](docs/ekran/sokak.png) | ![Giyim Mağazası bölümü: rafların üzerinden kaçış](docs/ekran/magaza.png) |
| **Sokak** | **Giyim Mağazası** |
| ![Park bölümü: gölet kenarında yürüyüş](docs/ekran/park.png) | ![Kuyumcu bölümü: vitrinlerin üzerinde gizlilik](docs/ekran/kuyumcu.png) |
| **Park** | **Kuyumcu** |
| ![Rota haritası: Sokak, Semt Pazarı ya da Taksi seçimi](docs/ekran/rota.png) | ![Son Viraj bölümü: elinde buketle gün batımı](docs/ekran/son-viraj.png) |
| **Rota haritası** | **Son Viraj** |

## Hikâye

Oyun yatak odasında, pijamayla başlar. Saat 07:30, hedef gün batımı (19:00).

1. **Giyim Mağazası**: indirim kalabalığından kaç, kabinde takım elbiseyi giy.
2. **Kuyumcu**: lazerlerin ve devriye gezen görevlinin arasından gizlice geçip tektaşı al.
3. **Çiçekçi**: sevgilinin en sevdiği çiçekleri topla.
4. **Son Viraj**: günün bütün şanssızlıklarının arkasındaki mühendis **Evren**'i yen ve kapıya vaktinde var.

Hikâye durakları arasındaki yolculuğu **rota haritasından** sen seçersin: sokak mı pazar mı, park mı metro mu, yoksa pahalı ama hızlı bir taksi mi? Her seçim saati ilerletir ve varış saatine göre son değişir.

## Öne çıkanlar

- **11 bölüm**: Yatak Odası, Apartman, Sokak, Giyim Mağazası, Semt Pazarı, Park, Kuyumcu, Metro, Çiçekçi, Köprü ve Son Viraj.
- **47 farklı ölüm**, her biri kendi komik açıklaması ve ipucuyla. Hepsi **Ölüm Albümü**'nde toplanır.
- **15 tılsım**: Bisiklet Kaskı'ndan Nazar Boncuğu'na, Süper Pelerin'den Sigorta Poliçesi'ne. Bölüm aralarında seçilir, belirli ölüm türlerinden korur.
- **3 oyun modu**: Normal, Tek Can ve oyunu bitirince açılan **Kötü Gün** (rüzgârlı, kaygan, ters, hafif, sisli ya da telaşlı gün).
- **İki aşamalı final boss**: havaya kalkan bir arena ve bulutlu bir geçiş sahnesiyle.
- **Kodla üretilen ses ve müzik**: elektrikli piyano, telli çalgılar, flüt, zil, ped ve davul. Harici ses dosyası yoktur.
- **Piksel sanat sunumu**: dünya 640×360 sanal çözünürlükte çizilir, arayüz yazıları net kalır.

## Oynanış

**Hareket**
- Değişken yükseklikte zıplama, duvardan duvara zıplama, koşarken eğilip kayma.
- Koşan hayvanların ve insanların kafasına basıp sekme.
- Coyote time, zıplama tamponu, erken uyarılar ve hızlı tekrar (R) ile affedici kontroller. Tırmanma odasında takılırsan bir süre sonra merdiven belirir.

**Bölümler**
- Çöp kovaları, elektrik dolapları, büfeler, raflar ve lambaderler üzerinden ilerleyen platform düzenleri.
- Altından eğilerek geçilen panolar, çukurlar, zıplatan minderler, hareketli platformlar ve açılan köprüler.
- Apartmanda kat kat tırmanma, mağazada kovalamaca, kuyumcuda gizlilik.
- Canlılar çevreyi tanır: koşan kediler ve köpekler eşyalara çarpınca geri döner, panoların altından yalnızca boyu kısa olanlar geçebilir.

**İlerleme**
- **Saat**: bölüm süresi, ölümler, çukurlar ve rota seçimi saati ilerletir. Çukura düşmek öldürmez, yalnızca zaman kaybettirir.
- **Madalyalar**: her bölümde ölmeden bitirme, süre hedefi ve 3 gizli uğurlu yonca.
- **Açılımlar**: albümde farklı ölüm topladıkça yeni tılsımlar ve **Gardırop**'ta yeni kıyafetler açılır.
- **Can**: Normal modda 3 canla başlanır, bölüm sonlarında can kazanılır (en fazla 5).
- **Devam Et**: yarım kalan tur, kalınan bölümün başından sürer.

## Final: Evren'e karşı

Son Viraj'da robotları yapan mühendis **Evren** uçan kontrol kapsülüyle karşına çıkar.

1. **Kalpleri topla**: Evren piyano, yıldırım, göktaşı ve güvercin yağdırırken arenada beliren 5 kalbi topla.
2. **Zemin kopar**: Evren sinirlenir ve ayağının altındaki kaldırımı koparıp havaya kaldırır. Bulutlar ekranı kaplar: *Boss Fight (Aşk Her Şeyi Yener mi?)*
3. **Havada dövüş**: gökyüzünde süzülen 5 kopuk kaldırım parçası arasında zıplayarak saldırılardan kaç ve kalplerini Evren'e fırlat.

## Kontroller

| Klavye | PlayStation kolu | Eylem |
| --- | --- | --- |
| A D / ← → | Yön tuşları / sol çubuk | Yürü |
| Boşluk / W | ✕ | Zıpla (basılı tut: daha yüksek) |
| S / ↓ | Yön ↓ | Eğil, koşarken kay |
| F / J | □ | Kalp fırlat (final) |
| R | △ | Tekrar dene |
| Esc | Options | Duraklat |
| F11 | | Tam ekran |

Xbox ve diğer kollar da desteklenir. **Ayarlar → Kontroller** ekranından her eylem için iki klavye tuşu ve bir kol düğmesi yeniden atanabilir. Ekrandaki tuş ipuçları son kullanılan aygıta göre değişir. Kolda ölüm ve darbelerde titreşim vardır.

**Ayarlar**: müzik ve efekt sesi, tam ekran, ekran sarsıntısı, kol titreşimi, tuş atama.

## Kurulum ve çalıştırma

**Gereksinim:** [Godot 4.7](https://godotengine.org/download) (standart sürüm, .NET gerekmez).

```bash
git clone https://github.com/Ibrahim-Taskiran/bir-demet-sanssizlik.git
cd bir-demet-sanssizlik
godot --path .
```

Alternatif olarak Godot'ta `project.godot` dosyasını açıp **F5** ile çalıştırabilirsiniz. Windows'ta Godot 4.7.2 winget ile kuruluysa (`winget install GodotEngine.GodotEngine`) `Oyna.bat` oyunu doğrudan başlatır.

## Teknik yapı

Oyun yaklaşık 12.600 satır GDScript'ten oluşur ve büyük ölçüde koddan kurulur: bölümler, tehlikeler, karakterler ve arayüz çalışma anında oluşturulur ve `_draw()` ile çizilir.

| Bileşen | Açıklama |
| --- | --- |
| **Çizim** | Karakterler ve dokular metin olarak saklanan piksel parçalardan (`assets/px`) kurulur. Görseller sanal piksel ızgarasına oturtulur. |
| **Ekran sonrası shader** | Piksel ızgarası, renk doygunluğu, kenar kararması ve ölüm anlarında renk ayrışması. |
| **Ses** | Bütün efektler ve müzik çalışma anında sentezlenir; yankı ve koro efektleri dahil. |
| **Tehlikeler** | Ortak `Hazard` sınıfından türeyen 15 tehlike türü (`scripts/hazards/`). |
| **Kayıt** | İlerleme, albüm, madalyalar, ayarlar ve yarım kalan tur kullanıcı klasöründe saklanır. |

```
scenes/main.tscn            Giriş sahnesi
scripts/game.gd             Oyun durumu, bölümler, ölümler, tılsımlar, kayıt
scripts/stage.gd            Bölüm kurulumu, kamera, ölüm akışı
scripts/player.gd           Oyuncu hareketi ve ölüm animasyonları
scripts/geo.gd              Platformlar, odalar, çukurlar, yoncalar
scripts/bg.gd, sky.gd       Bölüm arka planları
scripts/hazards/            Tehlikeler (düşen nesneler, koşan hayvanlar, tuzaklar)
scripts/chase.gd            Mağaza kovalaması
scripts/stealth.gd          Kuyumcu gizlilik bölümü
scripts/boss.gd             Final boss
scripts/route_map.gd        Rota haritası
scripts/art.gd, px*.gd      Çizim yardımcıları ve piksel karakterler
scripts/sfx.gd              Kodla ses ve müzik üretimi
scripts/particles.gd        Parçacık efektleri
scripts/title.gd, hud.gd    Ana menü, oyun içi arayüz ve diğer ekranlar
shaders/                    Ekran sonrası (post) ve menü (pixel) shader'ları
assets/                     Yazı tipleri, piksel parçalar, görseller
tools/                      Test, ekran görüntüsü ve görsel üretim betikleri
```

## Test

Otomatik testler, oyunu kendi kendine oynayan bir test botuyla çalışır.

```powershell
# Bütün bölümleri ve ekranları çalıştırır; betik hatası ya da çökmede başarısız olur
powershell -ExecutionPolicy Bypass -File tools/smoke.ps1

# Belirli anların ekran görüntüsünü alır (pencere ekran dışında açılır)
powershell -ExecutionPolicy Bypass -File tools/shots.ps1 -Out shots stage3@8 title
```

Doğrudan Godot ile:

```bash
godot --path . -- --auto --god --at=boss --shot=stage10@12
```

| Argüman | Etki |
| --- | --- |
| `--auto` | Test botu oyunu oynar |
| `--shot=<ekran>@<saniye>` | Ekran görüntüsü alıp çıkar: `stage0`–`stage10`, `title`, `charm`, `map`, `album`, `wardrobe`, `pause`, `settings`, `controls`, `ending`, `death`, `gameover` |
| `--god` | Ölümsüzlük |
| `--at=<oda>` | Oyuncuyu bir odanın önüne koyar (`boss`, `wall`, `tunnel`, `steps` ya da bir x değeri) |
| `--kinds=<a,b>` | Belirli tehlikeleri zorlar |

Test argümanları yalnızca hata ayıklama derlemesinde etkindir.

## Geliştirici araçları

Hata ayıklama derlemesinde ana menüde **Admin** paneli görünür; dışa aktarılmış oyunda yoktur. İstenen bölüme ya da doğrudan final sahnesine geçilebilir, ölümsüzlük açılıp kapatılabilir. Admin turları istatistiklere ve rekorlara yazılmaz. Komut satırından: `-- --admin=kuyumcu` ya da `-- --admin=final`.

## Görseller, yazı tipleri ve lisanslar

**Yazı tipleri**: [Tiny5](https://fonts.google.com/specimen/Tiny5) ve [Pixelify Sans](https://fonts.google.com/specimen/Pixelify+Sans), SIL Open Font License 1.1 (`assets/fonts/OFL-*.txt`).

**Yerel AI ile üretilen görseller**: `assets/ai/` içindeki binalar, tezgâhlar ve eşyalar, internete veri gönderilmeden yerel olarak üretildi:

- [ComfyUI](https://github.com/comfyanonymous/ComfyUI) (GPL-3.0)
- Stable Diffusion XL 1.0 base (CreativeML Open RAIL++-M)
- nerijs/pixel-art-xl LoRA (CreativeML Open RAIL-M)
- madebyollin/sdxl-vae-fp16-fix (MIT)

Promptlar ve seçilen seed'ler `tools/ai/*.json` dosyalarındadır. Üretim betiği (`tools/ai/gen.py`) görseli 8 kat küçültür, arka planı temizler ve renk paletini azaltır. Bir görsel eksikse oyun aynı nesnenin kodla çizilmiş hâline döner.

**Ses**: bütün ses ve müzik kodla üretilmiştir, harici ses dosyası kullanılmamıştır.
