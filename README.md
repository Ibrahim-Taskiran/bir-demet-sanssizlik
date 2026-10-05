# Bir Demet Şanssızlık 💐


**Bir Demet Şanssızlık**, Godot 4 ile yapılmış komik bir 2D roguelike-lite platform oyunu. Bugün büyük gün: sevgiline evlenme teklif edeceksin. Pijamayla uyanıyorsun; önce takım elbise, sonra tektaş yüzük, en son çiçek alıp gün batımında onun kapısına varman gerek. Ama evren başka planlar yapmış: düşen piyanolar, saldırgan kazlar, indirim kalabalıkları, güvenlik lazerleri ve kişisel bir yıldırım bulutu seni bekliyor.

## Hikâye

Oyun pijamayla başlar. Önce **Giyim Mağazası**nda indirim kalabalığından kaçıp kabinde takım elbiseyi giyersin. **Kuyumcu**da lazerlerin ve devriye gezen görevlinin arasından gizlice geçip tektaşı alırsın. **Çiçekçi**de sevgilinin sevdiği papatyaları toplarsın. Son Viraj'da seni durdurmak isteyen **Evren**'i yenersin ve gün batımında evlenme teklif edersin.

Hikâye durakları arasındaki yolculuk bölümlerini **rota haritasından** sen seçersin: sokak mı pazar mı, park mı metro mu, yoksa pahalı ama hızlı bir taksi mi?

## Oynanış

- **Platform hareketi:** zıpla (basılı tutunca daha yüksek), duvardan duvara zıpla, koşarken eğilip kay, koşan hayvanların ve insanların kafasına basıp sek
- **Piksel sanat görünümü:** dünya 640×360 sanal çözünürlükte keskin piksellerle çizilir (ekran sonrası shader, kamera piksel ızgarasına oturur); HUD ve menü yazıları net kalır. Arnavut kaldırımı, çerçeveli ve saksılı pencereli binalar, ahşap pazar tezgâhları
- **Platformlu bölümler:** çöp kovası, elektrik dolabı, büfe, raf, komodin, otomat gibi eşyaların ve trafik lambası / lambader tepelerinin üstünden zıplayarak ilerlersin; altından eğilerek geçilen asılı reklam panoları, çukurlar, zıplatan minderler, hareketli platformlar, açılan köprü. Apartmanda kat kat yukarı tırmanırsın
- **Engel bilen canlılar:** koşan kedi, köpek, velet ve diğerleri eşyalara çarpınca geri döner; pano altından sadece boyu kısa olanlar (kedi, köpek, kaz) geçebilir
- **Saat:** oyun 07:30'da başlar, hedef gün batımı (19:00). Bölüm süresi, ölümler, çukurlar ve yol seçimi saati ilerletir. Varış saatine göre son değişir
- **47 farklı ölüm:** her biri kendi komik açıklaması ve ipucuyla. Hepsini **Ölüm Albümü**'nde topla. Çukura düşmek öldürmez, sadece zaman kaybettirir
- **Madalyalar:** her bölümde ölmeden bitirme, süre hedefi ve 3 gizli uğurlu yonca
- **Tılsımlar:** bölüm aralarında kask, kaymaz çorap, köpek bisküvisi, nazar boncuğu gibi tılsımlardan birini seç
- **Açılımlar:** albümde farklı ölüm topladıkça yeni tılsımlar ve **Gardırop**'ta yeni pijama ve takım elbiseler açılır
- **Oyun modları:** Normal (3 can, bölüm sonunda +1), Tek Can ve oyunu bitirince açılan **Kötü Gün** (rüzgârlı, kaygan, ters, hafif, sisli ya da telaşlı gün)
- **Devam Et:** yarım kalan tur, kaldığın bölümün başından sürer
- **Affedici kontroller:** coyote time, zıplama tamponu, erken uyarılar, öğretici ipuçları, hızlı tekrar (R). Tırmanma odasında takılırsan bir süre sonra merdiven gelir
- **Ayarlar:** müzik ve efekt sesi, tam ekran (F11), ekran sarsıntısı, kol titreşimi, tuş atama
- **Görsel ve ses:** piksel sanat grafikler. Karakterler ve dokular elle çizilmiş piksel parçalardan (`assets/px`) kurulur; binalar, tezgâhlar ve eşyalar `assets/ai` içindeki piksel görsellerdir (çoğu yerel SDXL ile üretildi). Yazılar OFL lisanslı Tiny5 piksel yazı tipiyle. Üstte ekran sonrası shader (piksel ızgarası, renk doygunluğu, kenar kararması). Kodla üretilen müzik (elektrikli piyano, telli çalgı, flüt, zil, ped, davul) ve yankı/koro efektleri

## Admin menüsü

Yalnızca hata ayıklama (debug) sürümlerinde görünür; dışa aktarılmış oyunda yoktur. Ana menüdeki **Admin** düğmesi istenen bölüme (ya da doğrudan final sahnesine) götürür. Önceki hikâye durakları geçilmiş sayılır, yani takım elbise, yüzük ve buket hazırdır. Aynı panelden ölümsüzlük açılıp kapatılabilir. Admin turları zafer ve rekor istatistiklerine yazılmaz. Komut satırından: `-- --admin=kuyumcu` (ya da `final`).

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
scripts/art.gd, sfx.gd    Çizim yardımcıları ve kodla ses/müzik üretimi
scripts/px.gd, px_person.gd   Metin olarak saklanan piksel parçalar ve piksel karakterler
scripts/particles.gd      Parçacıklar (toz, kıvılcım, konfeti...)
scripts/npc.gd, bubble.gd, float_text.gd   Sabit karakterler, konuşma balonu, süzülen yazı
scripts/title.gd, hud.gd, death_screen.gd, charm_select.gd, album.gd, wardrobe.gd, ending.gd   Ekranlar
scripts/pause_menu.gd, settings.gd, controls.gd   Duraklatma, ayarlar, tuş atama
scripts/geo.gd            Platformlar, odalar, çukurlar, yoncalar
scripts/chase.gd, stealth.gd, boss.gd   Mağaza kovalaması, kuyumcu gizliliği, final boss
scripts/route_map.gd      Rota haritası
shaders/                  Ekran sonrası efekt (post) ve menü piksel görünümü (pixel)
assets/fonts/             OFL lisanslı yazı tipleri
assets/px/                Elle çizilmiş piksel parçalar ve dokular
assets/ai/                Yerel AI ile üretilmiş eşya ve bina görselleri
tools/                    Piksel doku/nesne üretme ve önizleme betikleri (px_*.py), AI görsel üretimi (ai/)
```

## AI ile üretilen görseller

`assets/ai/` içindeki binalar, tezgâhlar, eşyalar ve arka plan nesneleri yerel olarak (internete görsel göndermeden, ücretsiz) üretildi:

- **ComfyUI** (GPL-3.0) ile **Stable Diffusion XL 1.0 base** (CreativeML Open RAIL++-M), **nerijs/pixel-art-xl** LoRA (CreativeML Open RAIL-M) ve **madebyollin/sdxl-vae-fp16-fix** (MIT). Bu lisanslar ticari kullanıma izin verir (lisanslardaki kullanım kısıtlarına uyulmak şartıyla).
- Üretim: `tools/ai/gen.py tools/ai/pazar.json` (ComfyUI sunucusu `127.0.0.1:8188`'de açıkken, ComfyUI'nin python'u ile). Promptlar ve seçilen seed'ler `tools/ai/*.json` içinde; betik görseli 8x küçültür, beyaz arka planı siler, renkleri azaltır.
- Görsel yoksa oyun eski kodla çizilmiş hâline döner. `Art.tex()` / `Art.sprite()` görselleri sanal piksel ızgarasına oturtarak çizer.

## Test

Headless otomatik test (oyuncu kendi kendine yürür):

```bash
godot --headless --path . -- --auto --shot=stage3@8
```

`--shot=` için şu değerler kullanılabilir: `stage0`–`stage10`, `title`, `charm`, `map`, `album`, `wardrobe`, `pause`, `settings`, `controls`, `ending`, `death`, `gameover`. `--kinds=karpuz,kasa` belirli tehlikeleri zorlar, `--god` oyuncuyu ölümsüz yapar, `--at=wall` (ya da `tunnel`, `steps`, bir x değeri) oyuncuyu o odanın önüne koyar. `--headless` olmadan çalıştırınca ekran görüntüsü kullanıcı veri klasörüne kaydedilir (`--position -6000,-6000` pencereyi ekran dışında açar).
