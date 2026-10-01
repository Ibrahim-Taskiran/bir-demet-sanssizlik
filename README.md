# Bir Demet Şanssızlık 💐

> Sevgiline çiçek götürmek hiç bu kadar ölümcül olmamıştı.

**Bir Demet Şanssızlık**, Godot 4 ile yapılmış komik bir 2D roguelike-lite platform oyunu. Bugün sevgilinin doğum günü. Tek yapman gereken yataktan kalkıp çiçek almak ve ona götürmek. Ama evren başka planlar yapmış: düşen piyanolar, saldırgan kazlar, kaçak karpuzlar ve kişisel bir yıldırım bulutu seni bekliyor.

## Özellikler

- **9 bölüm:** Yatak Odası → Apartman → Sokak → Semt Pazarı → Park → Metro → Çiçekçi → Köprü → Son Viraj
- **Her denemede farklı tehlikeler:** her bölüm, tehlike havuzundan rastgele seçilir
- **39 farklı ölüm:** her biri kendi komik açıklaması ve ipucuyla. Hepsini **Ölüm Albümü**'nde topla
- **Tılsımlar:** bölüm aralarında kask, kaymaz çorap, köpek bisküvisi, nazar boncuğu gibi tılsımlardan birini seç
- **İki oyun modu:**
  - **Normal:** 3 canla başla, her bölüm sonunda +1 can (en fazla 5). Canın biterse yolculuk baştan başlar
  - **Tek Can:** tek bir ölüm ve her şey baştan. Sadece gerçek şanssızlar için
- **Sıfır dış dosya:** tüm grafikler, sesler ve müzik GDScript ile kodla üretilir

## Kontroller

| Tuş | Eylem |
| --- | --- |
| ← → / A D | Yürü |
| Boşluk / W / ↑ | Zıpla |
| ↓ / S | Eğil |
| R | Tekrar dene |
| Esc | Ana menü |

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
scripts/title.gd, hud.gd, death_screen.gd, charm_select.gd, album.gd, ending.gd   Ekranlar
```

## Test

Headless otomatik test (oyuncu kendi kendine yürür):

```bash
godot --headless --path . -- --auto --shot=stage3@8
```

`--shot=` için şu değerler kullanılabilir: `stage0`–`stage8`, `title`, `charm`, `album`, `ending`, `death`, `gameover`. `--kinds=karpuz,kasa` belirli tehlikeleri zorlar. `--headless` olmadan çalıştırınca ekran görüntüsü kullanıcı veri klasörüne kaydedilir.
