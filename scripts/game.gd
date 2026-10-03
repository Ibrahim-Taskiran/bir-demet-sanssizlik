extends Node
## Oyunun merkezi: kayıt, tur durumu, ölüm albümü, tılsımlar ve ekran geçişleri.

const SAVE_PATH := "user://kayit.json"
const SETTINGS_PATH := "user://ayarlar.json"
const RUN_PATH := "user://tur.json"

signal fullscreen_changed(on: bool)
const W := 1280.0
const H := 720.0

const STAGES := [
	{"id": "yatak", "name": "Yatak Odası", "flavor": "Saat 07:30. Bugün büyük gün: ona evlenme teklif edeceksin. Önce yataktan çık."},
	{"id": "apartman", "name": "Apartman", "flavor": "Altı kat merdiven, bir kapıcı ve meraklı komşular. Sen de pijamalısın."},
	{"id": "sokak", "name": "Sokak", "flavor": "Pijamayla sokaktasın. Herkes bakıyor. Hedef: giyim mağazası."},
	{"id": "magaza", "name": "Giyim Mağazası", "flavor": "Büyük indirim günü. Takım elbise kabinde seni bekliyor. Kalabalık da."},
	{"id": "pazar", "name": "Semt Pazarı", "flavor": "Takım elbiseyle pazardan geçmek. “Gel abi gel, damat mısın?”"},
	{"id": "park", "name": "Park", "flavor": "Kestirmeden gidiyorsun. Kazlar hariç her şey huzurlu."},
	{"id": "kuyumcu", "name": "Kuyumcu", "flavor": "Tektaş yüzük vitrinde parlıyor. Güvenlik sistemi de öyle."},
	{"id": "metro", "name": "Metro", "flavor": "Sabah trafiği. Cebinde yüzük, kalbinde heyecan, önünde turnike."},
	{"id": "cicekci", "name": "Çiçekçi", "flavor": "Güller, papatyalar ve şüpheli derecede aç bir bitki."},
	{"id": "kopru", "name": "Köprü", "flavor": "Elinde buket, cebinde yüzük. Balıkçılar da oltalarıyla hazır."},
	{"id": "son", "name": "Son Viraj", "flavor": "Gün batıyor ve o seni bekliyor. Evine sadece bir cadde kaldı."},
]

## Rota: sabit hikâye durakları ve aralarında seçilen yolculuk bölümleri.
## "leg": seçenekler (oyuncu haritada birini ya da taksiyi seçer)
const ROUTE_PLAN := [
	{"fixed": "yatak"}, {"fixed": "apartman"},
	{"leg": ["sokak", "pazar"]}, {"fixed": "magaza"},
	{"leg": ["park", "pazar", "sokak"]}, {"fixed": "kuyumcu"},
	{"leg": ["metro", "park"]}, {"fixed": "cicekci"},
	{"leg": ["kopru", "metro"]}, {"fixed": "son"},
]
## Haritadaki yolun saat maliyeti (dakika) ve kısa açıklaması
const TRAVEL := {
	"sokak": {"min": 20, "d": "Kısa yol, ama yukarıdan bir şeyler düşüyor."},
	"pazar": {"min": 35, "d": "Uzun ve kalabalık, ama zıplatan tenteler var."},
	"park": {"min": 30, "d": "Yeşil ve sakin. Kazlar dışında."},
	"metro": {"min": 15, "d": "En hızlısı. Turnikeye dikkat."},
	"kopru": {"min": 25, "d": "Manzaralı. Balıkçılar oltalarıyla hazır."},
	"taksi": {"min": 85, "d": "Bölümü atla. Trafik yüzünden saat uçar gider."},
}
const SUNSET := 1140.0
const CLOCK_RATE := 0.3
const DEATH_MINUTES := 10.0
const MODIFIERS := {
	"ruzgar": {"n": "Rüzgarlı Gün", "d": "Havadayken sürekli sağa savrulursun."},
	"kaygan": {"n": "Kaygan Gün", "d": "Her yer buz gibi. Durmak zor."},
	"ters": {"n": "Ters Gün", "d": "Sağ sol karıştı. Gerçekten."},
	"hafif": {"n": "Hafif Gün", "d": "Yerçekimi izinde. Daha yükseğe zıplarsın."},
	"sisli": {"n": "Sisli Gün", "d": "Önünü zor görüyorsun."},
	"telasli": {"n": "Telaşlı Gün", "d": "Her şey %20 daha hızlı."},
}

const MAX_LIVES := 5
const START_LIVES := 3
const MODES := {
	"normal": {"n": "Normal", "d": "3 canla başla, her bölümü bitirince +1 can (en fazla 5). Canın biterse yolculuk baştan başlar."},
	"tek": {"n": "Tek Can", "d": "Tek bir ölüm ve her şey baştan. Tılsımlar da gider. Sadece gerçek şanssızlar için."},
	"kotu": {"n": "Kötü Gün", "d": "Normal kurallar, ama evren bugün ayrıca bir garip: her turda rastgele bir kötü gün kuralı."},
}

# t: başlık, d: açıklama, c: kategori (tılsımlar buna göre korur), s: bölüm, h: ipucu
const DEATHS := {
	"ertele": {"t": "Ertele Tuşu", "c": "uyku", "s": "yatak",
		"d": "“Beş dakika daha” dedi. Gözlerini açtığında yıl 2071'di ve telefonunda 4.816 cevapsız arama vardı.",
		"h": "Alarm çalınca herhangi bir tuşa bas."},
	"lego": {"t": "Lego", "c": "zemin", "s": "yatak",
		"d": "Karanlıkta tek bir Lego parçası. Tek ayak üstünde zıplaya zıplaya açık pencereye kadar gitti. Gerisini yerçekimi halletti.",
		"h": "Yerdeki küçük renkli şeylerin üstünden zıpla."},
	"kedi": {"t": "Kedi", "c": "hayvan", "s": "yatak",
		"d": "Kedi tam adım atacağı anda ayaklarının arasından geçti. Sonra düşüşünü tamamen tarafsız bir ifadeyle izledi.",
		"h": "Kedi “Miyav” dediğinde zıpla."},
	"dolap": {"t": "Dolap Çığı", "c": "kafa", "s": "yatak",
		"d": "“Giyecek hiçbir şeyim yok” diye dolabı açtı. 347 parça kıyafetin altından bir daha çıkamadı.",
		"h": "Dolap sallanmaya başlarsa uzak dur ve bekle."},
	"kablo": {"t": "Şarj Kablosu", "c": "zemin", "s": "yatak",
		"d": "Kabloya takılıp yüz üstü düştü. Telefonun şarjı %100 oldu. Onunki %0.",
		"h": "Kablonun üstünden zıpla."},
	"vantilator": {"t": "Tavan Vantilatörü", "c": "kafa", "s": "yatak",
		"d": "Vantilatör yıllardır tavana tek bir vidayla tutunuyordu. Tam bugün, tam o altından geçerken bırakmaya karar verdi.",
		"h": "Vantilatör sallanınca gölgesinin düştüğü yere gitme."},
	"kaygan": {"t": "Kaygan Zemin", "c": "kayma", "s": "apartman",
		"d": "Levhada kocaman “DİKKAT KAYGAN ZEMİN” yazıyordu. Okudu. Anladı. Kaydı. Altı kat boyunca.",
		"h": "Islak zeminin üstünden zıpla."},
	"levha": {"t": "Uyarı Levhası", "c": "kafa", "s": "apartman",
		"d": "Kaygan zeminden kurtulunca sevinmek için durdu. Uyarı levhası kafasına devrildi. Güvenlik önlemi, kazaların %100'ünü oluşturdu.",
		"h": "Levhayı geçince durma, yürümeye devam et."},
	"teyze": {"t": "Komşu Teyze", "c": "sosyal", "s": "apartman",
		"d": "“Oğlum sen kimlerdensin?” diye başlayan sohbet altı saat sürdü. Üç fincan kahve, bir fal ve teyzenin yeğeniyle bir nişanla bitti.",
		"h": "Teyzenin üstünden zıpla ya da yakalanmadan hızla geç."},
	"velet": {"t": "3. Kattaki Velet", "c": "arac", "s": "apartman",
		"d": "Bisikletinin yan tekerleklerini bu sabah çıkarmışlardı. Frenlerini de.",
		"h": "Zil sesini duyunca zıplamaya hazırlan."},
	"cop": {"t": "Çöp Poşeti", "c": "kafa", "s": "apartman",
		"d": "Kapıcı çöpü yine merdiven boşluğundan attı. Poşette bütün bir karpuz vardı. Kimse nedenini sormadı.",
		"h": "Yukarıdan ses gelirse yerdeki gölgeye bak."},
	"piyano": {"t": "Piyano", "c": "kafa", "s": "sokak",
		"d": "Evet, bir piyano. Gerçekten. Nakliyeciler “Tuttuk abi, tuttuk” diyordu. Tutmamışlardı.",
		"h": "Önünde büyüyen bir gölge varsa dur ya da geri çekil."},
	"tabure": {"t": "Piyano Taburesi", "c": "kafa", "s": "sokak",
		"d": "Piyanodan ustaca kaçtı. Taburesini kimse hesaba katmamıştı. Hiç kimse.",
		"h": "Piyano düştükten sonra da yukarıya dikkat et."},
	"rogar": {"t": "Rögar Kapağı", "c": "cukur", "s": "sokak",
		"d": "Kapak kapalı görünüyordu. Görünüyordu.",
		"h": "Rögar kapaklarına basma, üstünden zıpla."},
	"muz": {"t": "Muz Kabuğu", "c": "kayma", "s": "sokak",
		"d": "Birinci muz kabuğunu fark edip üstünden atladı. İkincisini kimse fark etmez.",
		"h": "Muz kabuğunu atlarken nereye ineceğine bak."},
	"guvercin": {"t": "Güvercin Sürüsü", "c": "hayvan", "s": "sokak",
		"d": "Cebinde yarım simit vardı. 41 güvercin onu yem olarak sınıflandırdı ve alıp götürdü.",
		"h": "Kanat sesi duyunca eğil (↓)."},
	"otobus": {"t": "Otobüs ve Birikinti", "c": "arac", "s": "sokak",
		"d": "Otobüs su birikintisine daldı. Oluşan dalga 4 metreydi. Şoför “Görmedim abi” dedi.",
		"h": "Korna sesini duyunca birikintiden uzak dur."},
	"scooter": {"t": "Elektrikli Scooter", "c": "arac", "s": "sokak",
		"d": "Dakikası 3,5 lira. Kaskı yok, freni yok, sürücüsü 11 yaşında.",
		"h": "Uğultuyu duyunca zıpla."},
	"saksi": {"t": "Saksı", "c": "kafa", "s": "sokak",
		"d": "Düşen yaprağa güldü. Yaprağın saksısı ona gülmedi.",
		"h": "Yaprak düştükten sonra da yukarı bak."},
	"kaz": {"t": "Kaz", "c": "hayvan", "s": "park",
		"d": "Kaza bakmaması gerekiyordu. Baktı. Kaz da ona baktı. Olayın görüntüleri hâlâ parkın güvenlik kamerasında izleniyor.",
		"h": "Kazın üstünden zıpla, sonra hiç durmadan yürü."},
	"frizbi": {"t": "Frizbi", "c": "kafa", "s": "park",
		"d": "Tam alnının ortasından. Frizbi federasyonu atışa 10 puan verdi.",
		"h": "Havada dönen bir şey gelirse eğil."},
	"kopek": {"t": "Golden Retriever", "c": "hayvan", "s": "park",
		"d": "Köpek frizbiyi kaçırdı. Onu kaçırmadı. 38 kilo sevgi, saatte 40 kilometre hızla.",
		"h": "Frizbiden sonra arkadan gelen köpeğin üstünden zıpla."},
	"yildirim": {"t": "Yıldırım", "c": "elektrik", "s": "park",
		"d": "Yıldırım çarpma olasılığı 1/15.000'dir. Kişisel bir bulutunuz varsa 1/1.",
		"h": "Bulut peşindeyken asla durma."},
	"ari": {"t": "Arı Kovanı", "c": "doga", "s": "park",
		"d": "Kovana dokunmadı bile. Arılar yine de ona dokundu. Toplam 212 kez.",
		"h": "Arılar kovalarken durma."},
	"hapsirik": {"t": "Hapşırık", "c": "doga", "s": "cicekci",
		"d": "Polen alerjisi olduğunu çiçekçide öğrendi. Hapşırığın hızı 160 km/s'ydi. Vitrin camınınki 0.",
		"h": "Sarı polen bulutlarına üst üste değme."},
	"kaktus": {"t": "Kaktüs", "c": "kafa", "s": "cicekci",
		"d": "Raftaki kaktüs “Beni de al” der gibi bakıyordu. Aldı. Kafasıyla.",
		"h": "Raftaki saksı sallanıyorsa gölgesine dikkat et."},
	"etobur": {"t": "Etobur Bitki", "c": "doga", "s": "cicekci",
		"d": "Çiçekçi “Merak etme, sadece sinek yer” demişti. Çiçekçi yalan söylemişti.",
		"h": "Bitki ağzını açınca eğil (↓) ya da geri çekil."},
	"kirmizi": {"t": "Kırmızı Işık", "c": "arac", "s": "son",
		"d": "Kırmızıda geçti. Kamyon ise yeşilde geçiyordu. Kural kuraldır.",
		"h": "Yeşil ışığı bekle."},
	"kurye": {"t": "Motokurye", "c": "arac", "s": "son",
		"d": "Yeşilde geçti. Motokurye için kırmızı, sarı ve yeşil sadece birer renk.",
		"h": "Yeşil yanınca arkadan gelen motorun üstünden zıpla."},
	"gokta": {"t": "Göktaşı", "c": "kozmik", "s": "son",
		"d": "4,5 milyar yıllık bir kaya uzayı aştı, atmosferi deldi ve tam onu buldu. Kaskı olsa da bir şey değişmezdi.",
		"h": "Gökyüzünde parlayan bir şey görürsen... koş ya da geri dön."},
	"marti": {"t": "Martı", "c": "hayvan", "s": "son",
		"d": "Martı çiçekleri istedi. Vermedi. Martılar “hayır” cevabını kabul etmez.",
		"h": "Martı alçaldığında eğil."},
	"cihuahua": {"t": "Minik Köpek", "c": "hayvan", "s": "son",
		"d": "Sevgilisinin iki kiloluk Chihuahua'sı onu tehdit olarak algıladı. Belki de haklıydı.",
		"h": "Küçük olması zararsız olduğu anlamına gelmez. Zıpla."},
	"karpuz": {"t": "Kaçak Karpuz", "c": "zemin", "s": "pazar",
		"d": "Pazarcı “Kesmeden alana karpuz bedava!” diye bağırdı. Karpuz bunu duydu ve kaçmaya karar verdi. Kaçış rotası tam onun üstündendi.",
		"h": "Tezgâhtan yuvarlanan karpuzun üstünden zıpla."},
	"domates": {"t": "Çürük Domates", "c": "kafa", "s": "pazar",
		"d": "Pazarcı çürük domatesi çöpe değil, havaya fırlattı. Nedenini kendisi de bilmiyordu. Domates çok iyi biliyordu.",
		"h": "Pazarcı “Hooop!” diye bağırınca eğil (↓)."},
	"kasa": {"t": "Kasa Kulesi", "c": "kafa", "s": "pazar",
		"d": "Biri en alttaki kasadan tek bir portakal çekti. Fizik kurallarına göre üstteki 14 kasanın gidebileceği tek bir yer vardı.",
		"h": "Kasalar sallanırsa yerdeki gölgeye bak ve geri çekil."},
	"turnike": {"t": "Turnike", "c": "zemin", "s": "metro",
		"d": "Kartında 1,40 lira eksik vardı. Turnike bunu şahsına yapılmış bir hakaret olarak algıladı.",
		"h": "Turnikenin üstünden zıpla. Kart basmak kimin aklına gelir ki?"},
	"yolcu": {"t": "Geç Kalan Yolcu", "c": "sosyal", "s": "metro",
		"d": "Metro kapısı kapanıyordu. Takım elbiseli adam 90 kiloyu saatte 40 kilometreye çıkardı. Arada o vardı.",
		"h": "“Tutun kapıyı!” sesini duyunca zıpla."},
	"olta": {"t": "Olta", "c": "kafa", "s": "kopru",
		"d": "Balıkçı oltasını geriye doğru savurdu. Günün ilk ve tek avı: 72 kilo, elinde çiçek var.",
		"h": "Arkadan “Vıııın!” sesi gelirse eğil (↓)."},
	"kosucu": {"t": "Sabah Koşucusu", "c": "sosyal", "s": "kopru",
		"d": "Koşucu kulaklığından hiçbir şey duymuyordu. Akıllı saatine göre bu sabah 10 kilometre, 2.400 kalori ve bir insan devirmişti.",
		"h": "Arkadan ayak sesleri gelirse zıpla."},
	"manken": {"t": "Manken", "c": "kafa", "s": "magaza",
		"d": "Raftaki manken ona doğru eğildi. Hayatında ilk kez biri ona bu kadar ilgi göstermişti. Bu kadarı fazlaydı.",
		"h": "Raftaki manken sallanınca gölgesinden uzak dur."},
	"indirim": {"t": "İndirim Kalabalığı", "c": "sosyal", "s": "magaza",
		"d": "Hoparlörden “Son 5 dakika, her şey %70 indirimli!” anonsu geldi. Teyzeler onu askılık sandı. Şu an bir vitrinde, üstünde “%70” etiketiyle duruyor.",
		"h": "“İNDİRİM!” sesini duyunca zıpla."},
	"aski": {"t": "Kaçak Askılık", "c": "arac", "s": "magaza",
		"d": "Tekerlekli askılık yokuş aşağı üstüne geldi. Mağazada yokuş yoktu. Fizik bu konuda açıklama yapmadı.",
		"h": "Tıkırtıyı duyunca zıpla."},
	"lazer": {"t": "Güvenlik Lazeri", "c": "elektrik", "s": "kuyumcu",
		"d": "Lazere değdiği an alarm çaldı, kapılar kilitlendi ve 14 polis aracı geldi. Yüzüğü alamadı ama bir sabıka kaydı aldı.",
		"h": "Kırmızı ışının üstünden zıpla."},
	"bekci": {"t": "Güvenlik Görevlisi", "c": "sosyal", "s": "kuyumcu",
		"d": "Görevli takım elbiseli ve aceleci birini “şüpheli” diye sınıflandırdı. Ragbiyi 20 yıl önce bırakmıştı. Becerilerini bırakmamıştı.",
		"h": "“DUR!” sesini duyunca zıpla."},
	"avize": {"t": "Kristal Avize", "c": "kafa", "s": "kuyumcu",
		"d": "Avize tam 4.000 kristalden oluşuyordu. Kuyumcunun sigortasına göre artık 4.001 parçadan oluşuyor.",
		"h": "Avize sallanınca altından çekil."},
}

# n: ad, d: açıklama, c: koruduğu kategoriler, col: renk, passive: kalıcı etki
const CHARMS := {
	"kask": {"n": "Bisiklet Kaskı", "d": "Kafana düşen ya da çarpan bir şeyi bir kez durdurur.", "c": ["kafa"], "col": Color("e0564a")},
	"terlik": {"n": "Kalın Terlik", "d": "Yerdeki bir tuzağı (Lego, kablo) bir kez affeder.", "c": ["zemin"], "col": Color("a0694a")},
	"corap": {"n": "Kaymaz Çorap", "d": "Bir kez kaymanı engeller.", "c": ["kayma"], "col": Color("6c8ed8")},
	"parasut": {"n": "Cep Paraşütü", "d": "Bir çukura düşersen seni geri fırlatır. Nasıl? Sorma.", "c": ["cukur"], "col": Color("9b6ad6")},
	"biskuvi": {"n": "Köpek Bisküvisi", "d": "Saldıran bir hayvanı bir kez oyalar.", "c": ["hayvan"], "col": Color("d9a35b")},
	"kulaklik": {"n": "Kulaklık", "d": "Bir sohbeti hiç duymamış gibi yapmanı sağlar.", "c": ["sosyal"], "col": Color("3fb8a0")},
	"yelek": {"n": "Reflektörlü Yelek", "d": "Bir araç seni son anda fark eder.", "c": ["arac"], "col": Color("f2a33a")},
	"ilac": {"n": "Antihistaminik", "d": "Polen, arı ya da bitki saldırısına karşı bir kez korur.", "c": ["doga"], "col": Color("e86fa4")},
	"cizme": {"n": "Lastik Çizme", "d": "Bir yıldırımı güvenle toprağa aktarır.", "c": ["elektrik"], "col": Color("f2d13a")},
	"nazar": {"n": "Nazar Boncuğu", "d": "Neredeyse her ölümü bir kez engeller. Neredeyse.", "c": [], "col": Color("2f6fd6")},
	"kahve": {"n": "Duble Kahve", "d": "Kalıcı: %15 daha hızlı yürürsün.", "c": [], "col": Color("7a4b2c"), "passive": true},
	"yay": {"n": "Yaylı Ayakkabı", "d": "Kalıcı: daha yükseğe zıplarsın.", "c": [], "col": Color("5fae4f"), "passive": true},
	# albümle açılan tılsımlar
	"sigorta": {"n": "Sigorta Poliçesi", "d": "Bir ölümde can kaybetmezsin. Ölürsün ama sigorta öder.", "c": [], "col": Color("4a8ad6")},
	"pelerin": {"n": "Süper Pelerin", "d": "Kalıcı: havada zıplama tuşunu basılı tut, yavaşça süzül.", "c": [], "col": Color("d6334a"), "passive": true},
	"para": {"n": "Uğurlu Para", "d": "Kalıcı: bölüm sonlarında +1 yerine +2 can.", "c": [], "col": Color("e0b44a"), "passive": true},
}

# Ölüm albümünde farklı ölüm sayısı arttıkça açılan şeyler.
# type: charm (tılsım havuzuna girer), pijama / suit (gardıropta seçilir)
const UNLOCKS := [
	{"id": "sigorta", "type": "charm", "need": 5},
	{"id": "kalp", "type": "pijama", "need": 8, "n": "Kalpli Pijama"},
	{"id": "pelerin", "type": "charm", "need": 12},
	{"id": "bordo", "type": "suit", "need": 16, "n": "Bordo Kadife Takım"},
	{"id": "para", "type": "charm", "need": 22},
	{"id": "yildiz", "type": "pijama", "need": 28, "n": "Yıldızlı Pijama"},
	{"id": "beyaz", "type": "suit", "need": 36, "n": "Beyaz Damatlık"},
	{"id": "altin", "type": "pijama", "need": 45, "n": "Altın Pijama"},
]
const PIJAMAS := {"mavi": "Çizgili Mavi Pijama", "kalp": "Kalpli Pijama", "yildiz": "Yıldızlı Pijama", "altin": "Altın Pijama"}
const SUITS := {"lacivert": "Lacivert Takım", "bordo": "Bordo Kadife Takım", "beyaz": "Beyaz Damatlık"}

# Öğretici ipuçları: her biri kayıt boyunca bir kez gösterilir.
const TIPS := {
	"move": "{left} {right} ile yürü, {jump} ile zıpla. Zıplama tuşunu uzun basarsan daha yükseğe çıkarsın.",
	"duck": "Kafa hizasında bir şey geliyor! {duck} ile eğil.",
	"falling": "Yerde büyüyen gölge = yukarıdan bir şey düşüyor. Gölgeden uzak dur!",
	"warn": "Ekran kenarındaki ünlem: o yönden bir şey geliyor.",
	"pit": "Rögar kapağı ya da çukur: üstünden zıpla.",
	"tunnel": "Alçak pano! Altından {duck} ile eğilerek geç, koşarken {duck}'e basarsan kayarsın.",
	"wall": "Eşyaların üstünden {jump} ile sırayla zıpla: önce alçak olan, sonra direğin tepesi.",
	"bounce": "Zıplatan minder: üstüne zıpla, seni yükseğe fırlatır.",
	"lift": "Hareketli platforma bin, yukarıdaki çıkıntıya atla.",
	"gap": "Çukura düşersen geri tırmanırsın ama zaman kaybedersin.",
	"stomp": "Koşan hayvanların ve insanların kafasına zıplayıp basabilirsin!",
	"stealth": "Lazerler yanıp söner: kapalıyken geç. Görevlinin fenerine yakalanma, vitrin arkasında {duck} ile saklan.",
	"flowers": "Sevgilin papatya sever: çiçekçiye varmadan en az 5 papatya topla.",
	"boss": "Evren'e karşı: beliren nazar boncuğunu kap! Üç boncuk onu yener.",
	"charm": "Tılsımlar seni bir kez kurtarır. Üstte hangilerinin sende olduğu yazar.",
}

# Bir sonraki bölümde işe yarayabilecek tılsımlar (seçimde öne çıkarılır)
const CHARM_HINTS := {
	"yatak": ["terlik", "kask", "biskuvi"],
	"apartman": ["corap", "kask", "kulaklik", "yelek"],
	"sokak": ["kask", "parasut", "corap", "biskuvi", "yelek"],
	"pazar": ["terlik", "kask", "corap", "biskuvi"],
	"magaza": ["kask", "kulaklik", "yelek", "corap"],
	"park": ["biskuvi", "kask", "cizme", "ilac"],
	"kuyumcu": ["cizme", "kulaklik", "kask", "corap"],
	"metro": ["terlik", "kulaklik", "corap"],
	"cicekci": ["ilac", "kask"],
	"kopru": ["kask", "kulaklik", "biskuvi", "cizme", "yelek"],
	"son": ["yelek", "biskuvi", "nazar", "kask"],
}

var root: Node
var current: Node
var fade: ColorRect
var font_title: Font
var font_body: Font
var ui_theme: Theme

# Kalıcı kayıt
var album := {}
var total_deaths := 0
var wins := 0
var best_run := -1
var tek_wins := 0
var games_over := 0
var best_time := -1.0
var stage_best := {}
var tips_seen := {}
var look := {"pijama": "mavi", "suit": "lacivert"}
var just_unlocked: Array = []
## Kötü gün değiştiricisi ("" = normal gün)
var modifier := ""
## Oyun içi saat (dakika). 07:30 = 450, gün batımı 19:00 = 1140.
var clock := 450.0
var insured := false

# Tur durumu
var stage_index := 0
## Bu turun bölüm kimlikleri; seçilmemiş yollar "?" olarak durur.
var route: Array = []
var stage_deaths := 0
var medals := {}
var last_medals: Array = []
var new_medals: Array = []
var run_deaths := 0
var mode := "normal"
var lives := START_LIVES
var game_over := false
var charms := {}
var charms_snapshot := {}
var run_log := {}
var run_time := 0.0
var last_stage_time := -1.0
var last_stage_record := false
var last_run_record := false

# Ayarlar (ayrı dosyada)
var settings := {"music": 0.8, "sfx": 0.9, "fullscreen": false, "shake": true, "rumble": true, "binds": {}}

# Hata ayıklama
var debug_auto := false
var debug_god := false
## Admin menüsünden başlatılan tur: rekor/zafer istatistiği yazılmaz.
var admin_run := false
var shot := ""
## Test: oyuncuyu bir odanın önüne ya da x'e koy (--at=wall, --at=tunnel, --at=1500)
var debug_at := ""
var force_kinds: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_setup_input()
	_setup_fonts()
	load_save()
	load_settings()
	var fl := CanvasLayer.new()
	fl.layer = 100
	add_child(fl)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0.105, 0.086, 0.14, 0.0)
	fl.add_child(fade)


# ---------------------------------------------------------------- kontroller

## Ayarlardan değiştirilebilen eylemler: iki klavye tuşu + bir kol düğmesi.
const BINDABLE := ["left", "right", "jump", "duck", "restart", "back"]
const ACTION_NAMES := {"left": "Sola yürü", "right": "Sağa yürü", "jump": "Zıpla", "duck": "Eğil",
	"restart": "Tekrar dene", "back": "Duraklat / Geri"}
const DEFAULT_BINDS := {
	"left": {"keys": [KEY_A, KEY_LEFT], "pad": JOY_BUTTON_DPAD_LEFT},
	"right": {"keys": [KEY_D, KEY_RIGHT], "pad": JOY_BUTTON_DPAD_RIGHT},
	"jump": {"keys": [KEY_SPACE, KEY_W], "pad": JOY_BUTTON_A},
	"duck": {"keys": [KEY_S, KEY_DOWN], "pad": JOY_BUTTON_DPAD_DOWN},
	"restart": {"keys": [KEY_R, KEY_NONE], "pad": JOY_BUTTON_Y},
	"back": {"keys": [KEY_ESCAPE, KEY_NONE], "pad": JOY_BUTTON_START},
}
const STICK_DEADZONE := 0.35

var binds := {}
## Son kullanılan giriş aygıtı kol mu? Ekrandaki tuş ipuçları buna göre değişir.
var using_pad := false


func _setup_input() -> void:
	binds = DEFAULT_BINDS.duplicate(true)
	# değiştirilemeyen eylemler
	var fixed := {
		"confirm": [KEY_ENTER, KEY_KP_ENTER],
		"fullscreen": [KEY_F11],
	}
	for action in fixed:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in fixed[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var pa := InputEventJoypadButton.new()
	pa.button_index = JOY_BUTTON_A
	InputMap.action_add_event("confirm", pa)
	apply_binds()


## binds sözlüğünü InputMap'e yazar. Sol analog çubuk ve ↑ ok her zaman çalışır.
func apply_binds() -> void:
	for action in BINDABLE:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		InputMap.action_set_deadzone(action, STICK_DEADZONE)
		var b: Dictionary = binds[action]
		for k in b["keys"]:
			if int(k) != KEY_NONE:
				var ev := InputEventKey.new()
				ev.physical_keycode = int(k)
				InputMap.action_add_event(action, ev)
		if int(b["pad"]) >= 0:
			var jb := InputEventJoypadButton.new()
			jb.button_index = int(b["pad"])
			InputMap.action_add_event(action, jb)
	# sabit yedekler: analog çubuk, ↑ ile zıplama, Esc ve Options her zaman geri/duraklat
	_add_axis("left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("duck", JOY_AXIS_LEFT_Y, 1.0)
	_ensure_key("jump", KEY_UP)
	_ensure_key("back", KEY_ESCAPE)
	var st := InputEventJoypadButton.new()
	st.button_index = JOY_BUTTON_START
	if not InputMap.action_has_event("back", st):
		InputMap.action_add_event("back", st)


func _add_axis(action: String, axis: JoyAxis, dir: float) -> void:
	var m := InputEventJoypadMotion.new()
	m.axis = axis
	m.axis_value = dir
	InputMap.action_add_event(action, m)


func _ensure_key(action: String, k: Key) -> void:
	for a in BINDABLE:
		for kk in binds[a]["keys"]:
			if int(kk) == k and a != action:
				return
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


## Bir tuşu/düğmeyi eyleme atar. Başka eylemde kullanılıyorsa iki eylem yer değiştirir.
func rebind(action: String, slot: String, code: int) -> void:
	var old: int
	if slot == "pad":
		old = int(binds[action]["pad"])
		for a in BINDABLE:
			if a != action and int(binds[a]["pad"]) == code:
				binds[a]["pad"] = old
		binds[action]["pad"] = code
	else:
		var i := int(slot)
		old = int(binds[action]["keys"][i])
		for a in BINDABLE:
			for j in 2:
				if (a != action or j != i) and int(binds[a]["keys"][j]) == code:
					binds[a]["keys"][j] = old
		binds[action]["keys"][i] = code
	apply_binds()
	settings["binds"] = binds
	save_settings()


func reset_binds() -> void:
	binds = DEFAULT_BINDS.duplicate(true)
	apply_binds()
	settings["binds"] = binds
	save_settings()


func _load_binds(data) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return
	for a in BINDABLE:
		var b = data.get(a)
		if typeof(b) != TYPE_DICTIONARY:
			continue
		var keys = b.get("keys", [])
		if typeof(keys) == TYPE_ARRAY and keys.size() == 2:
			binds[a]["keys"] = [int(keys[0]), int(keys[1])]
		if b.has("pad"):
			binds[a]["pad"] = int(b["pad"])
	apply_binds()


func key_name(code: int) -> String:
	if code == KEY_NONE:
		return "—"
	match code:
		KEY_SPACE: return "Boşluk"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_ESCAPE: return "Esc"
		KEY_ENTER: return "Enter"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
		KEY_BACKSPACE: return "Geri Sil"
	return OS.get_keycode_string(code)


## PlayStation kolu ise ✕ ○ □ △ adları, değilse Xbox adları.
func pad_name(button: int) -> String:
	if button < 0:
		return "—"
	var ps := true
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var n := Input.get_joy_name(pads[0]).to_lower()
		ps = n.contains("ps") or n.contains("dualsense") or n.contains("playstation") or n.contains("sony") or n.contains("dualshock")
	match button:
		JOY_BUTTON_A: return "✕" if ps else "A"
		JOY_BUTTON_B: return "○" if ps else "B"
		JOY_BUTTON_X: return "□" if ps else "X"
		JOY_BUTTON_Y: return "△" if ps else "Y"
		JOY_BUTTON_BACK: return "Create" if ps else "View"
		JOY_BUTTON_GUIDE: return "PS" if ps else "Xbox"
		JOY_BUTTON_START: return "Options" if ps else "Menu"
		JOY_BUTTON_LEFT_STICK: return "L3" if ps else "LS"
		JOY_BUTTON_RIGHT_STICK: return "R3" if ps else "RS"
		JOY_BUTTON_LEFT_SHOULDER: return "L1" if ps else "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "R1" if ps else "RB"
		JOY_BUTTON_DPAD_UP: return "Yön ↑"
		JOY_BUTTON_DPAD_DOWN: return "Yön ↓"
		JOY_BUTTON_DPAD_LEFT: return "Yön ←"
		JOY_BUTTON_DPAD_RIGHT: return "Yön →"
		JOY_BUTTON_MISC1: return "Mikrofon"
		JOY_BUTTON_TOUCHPAD: return "Dokunmatik"
	return "Düğme %d" % button


## Ekranda gösterilecek tuş adı: son kullanılan aygıta göre.
func label(action: String) -> String:
	if action == "confirm":
		return pad_name(JOY_BUTTON_A) if using_pad else "Enter"
	if not binds.has(action):
		return ""
	if using_pad:
		return pad_name(int(binds[action]["pad"]))
	var k := int(binds[action]["keys"][0])
	if k == KEY_NONE:
		k = int(binds[action]["keys"][1])
	return key_name(k)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
	if event.is_action_pressed("fullscreen"):
		set_setting("fullscreen", not bool(settings["fullscreen"]))
		save_settings()
		get_viewport().set_input_as_handled()


## Kol titreşimi (ayarlardan kapatılabilir).
func rumble(weak: float, strong: float, dur: float) -> void:
	if not settings["rumble"]:
		return
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), dur)


## Açık lisanslı (OFL) yazı tipleri: Baloo 2 başlıklar, Nunito metin. Simgeler için sistem yedeği.
func _setup_fonts() -> void:
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Segoe UI Symbol", "Segoe UI", "Arial"])
	font_title = _variable_font("res://assets/fonts/Baloo2.ttf", 800, sys)
	font_body = _variable_font("res://assets/fonts/Nunito.ttf", 700, sys)

	ui_theme = Theme.new()
	ui_theme.default_font = font_body
	ui_theme.default_font_size = 22
	ui_theme.set_stylebox("normal", "Button", _box(Color("fff4e6")))
	ui_theme.set_stylebox("hover", "Button", _box(Color("ffd166")))
	ui_theme.set_stylebox("pressed", "Button", _box(Color("f4a259")))
	ui_theme.set_stylebox("disabled", "Button", _box(Color("8a8491")))
	ui_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color("ffffff"), 4))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		ui_theme.set_color(c, "Button", Color("2b2233"))


func _variable_font(path: String, weight: int, fallback: Font) -> Font:
	var base: FontFile = load(path)
	if base == null:
		return fallback
	base.fallbacks = [fallback]
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return v


func _box(bg: Color, border: Color = Color("2b2233"), bw: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(18)
	s.anti_aliasing = true
	if bg.a > 0.0:
		s.shadow_color = Color(0, 0, 0, 0.22)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


# ---------------------------------------------------------------- kayıt

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var a = data.get("album", {})
	if typeof(a) == TYPE_DICTIONARY:
		for k in a:
			album[k] = int(a[k])
	total_deaths = int(data.get("total", 0))
	wins = int(data.get("wins", 0))
	best_run = int(data.get("best", -1))
	tek_wins = int(data.get("tek_wins", 0))
	games_over = int(data.get("games_over", 0))
	best_time = float(data.get("best_time", -1.0))
	var md = data.get("medals", {})
	if typeof(md) == TYPE_DICTIONARY:
		for k in md:
			if typeof(md[k]) == TYPE_ARRAY and md[k].size() == 3:
				medals[k] = [bool(md[k][0]), bool(md[k][1]), bool(md[k][2])]
	var lk = data.get("look", {})
	if typeof(lk) == TYPE_DICTIONARY:
		if PIJAMAS.has(str(lk.get("pijama", ""))):
			look["pijama"] = str(lk["pijama"])
		if SUITS.has(str(lk.get("suit", ""))):
			look["suit"] = str(lk["suit"])
	var ts = data.get("tips", {})
	if typeof(ts) == TYPE_DICTIONARY:
		tips_seen = ts
	var sb = data.get("stage_best", {})
	if typeof(sb) == TYPE_DICTIONARY:
		for k in sb:
			stage_best[k] = float(sb[k])
	if MODES.has(str(data.get("mode", ""))):
		mode = str(data.get("mode"))


func save() -> void:
	if shot != "":
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"album": album, "total": total_deaths, "wins": wins, "best": best_run,
		"tek_wins": tek_wins, "games_over": games_over, "mode": mode, "best_time": best_time, "stage_best": stage_best, "tips": tips_seen, "look": look, "medals": medals}))


# ---------------------------------------------------------------- ayarlar

func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f:
			var data = JSON.parse_string(f.get_as_text())
			if typeof(data) == TYPE_DICTIONARY:
				for k in settings:
					if data.has(k) and typeof(data[k]) == typeof(settings[k]):
						settings[k] = data[k]
				_load_binds(data.get("binds"))
	for k in settings:
		_apply_setting(k)


func save_settings() -> void:
	if shot != "":
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func set_setting(key: String, value) -> void:
	settings[key] = value
	_apply_setting(key)


func _apply_setting(key: String) -> void:
	match key:
		"music", "sfx":
			var bus := AudioServer.get_bus_index("Music" if key == "music" else "SFX")
			if bus >= 0:
				var v := float(settings[key])
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
				AudioServer.set_bus_mute(bus, v <= 0.001)
		"fullscreen":
			if DisplayServer.get_name() == "headless":
				return
			var on := bool(settings["fullscreen"])
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
			fullscreen_changed.emit(on)


## Ayarlar panelini açar; kapanınca on_close çağrılır.
## Piksel sanat: sahnenin çizimlerini büyük piksellerle gösterir; ui (verilirse) üstte net kalır.
func pixelate(scene: Node, ui: Control = null) -> void:
	var pl := CanvasLayer.new()
	pl.layer = 1
	scene.add_child(pl)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/pixel.gdshader")
	r.material = mat
	pl.add_child(r)
	if ui:
		var ul := CanvasLayer.new()
		ul.layer = 2
		scene.add_child(ul)
		ui.reparent(ul, false)


func open_settings(parent: Node, on_close: Callable = Callable()) -> void:
	var p: CanvasLayer = load("res://scripts/settings.gd").new()
	if on_close.is_valid():
		p.closed.connect(on_close)
	parent.add_child(p)


# ---------------------------------------------------------------- ekranlar

func boot(r: Node) -> void:
	root = r
	for a in OS.get_cmdline_user_args():
		if a == "--auto":
			debug_auto = true
		elif a == "--god":
			debug_god = true
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--at="):
			debug_at = a.substr(5)
		elif a.begins_with("--kinds="):
			force_kinds = Array(a.substr(8).split(","))
		elif a.begins_with("--admin="):
			admin_start.call_deferred(a.substr(8))
			return
	if shot != "":
		_do_shot()
	else:
		goto_title()


func change(script: Script) -> Node:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if current and is_instance_valid(current):
		current.queue_free()
	var n: Node = script.new()
	current = n
	root.add_child(n)
	fade.color.a = 1.0
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(fade, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return n


func goto_title() -> void:
	change(load("res://scripts/title.gd"))


func goto_album() -> void:
	change(load("res://scripts/album.gd"))


func goto_wardrobe() -> void:
	change(load("res://scripts/wardrobe.gd"))


func new_run(m: String = "") -> void:
	if MODES.has(m):
		mode = m
	modifier = ""
	if mode == "kotu":
		modifier = MODIFIERS.keys()[randi() % MODIFIERS.size()]
	route = []
	for step in ROUTE_PLAN:
		route.append(step.get("fixed", "?"))
	clock = 450.0
	admin_run = false
	stage_deaths = 0
	stage_index = 0
	run_deaths = 0
	lives = 1 if mode == "tek" else START_LIVES
	game_over = false
	charms = {}
	run_log = {}
	run_time = 0.0
	last_stage_time = -1.0
	last_run_record = false
	start_stage()


func start_stage() -> void:
	charms_snapshot = charms.duplicate()
	stage_deaths = 0
	save_run()
	change(load("res://scripts/stage.gd"))


## Admin: istenen bölümden başlar. Önceki hikâye durakları ziyaret edilmiş sayılır
## (takım elbise, yüzük, buket hazır). id == "final" ise doğrudan bitiş sahnesi.
func admin_start(id: String) -> void:
	new_run_state()
	admin_run = true
	route = []
	for s in STAGES:
		route.append(s["id"])
	if id == "final":
		stage_index = route.size()
		clock = 1100.0
		change(load("res://scripts/ending.gd"))
		return
	stage_index = maxi(0, route.find(id))
	clock = 450.0 + stage_index * 55.0
	start_stage()


## new_run'ın sahne değiştirmeyen kısmı (admin için).
func new_run_state() -> void:
	mode = "normal"
	modifier = ""
	stage_deaths = 0
	run_deaths = 0
	lives = MAX_LIVES
	game_over = false
	charms = {}
	run_log = {}
	run_time = 0.0
	last_stage_time = -1.0
	last_run_record = false


## Tılsım seçiminden sonra: sıradaki yol seçilmemişse haritaya, değilse bölüme.
func after_charm() -> void:
	if stage_index < route.size() and route[stage_index] == "?":
		change(load("res://scripts/route_map.gd"))
	else:
		start_stage()


## Haritada seçilen yol. "taksi" bölümü atlar ama saate pahalıya patlar.
func choose_leg(id: String) -> void:
	add_clock(float(TRAVEL[id]["min"]))
	if id == "taksi":
		route.remove_at(stage_index)
		if stage_index < route.size() and route[stage_index] == "?":
			change(load("res://scripts/route_map.gd"))
		else:
			start_stage()
		return
	route[stage_index] = id
	start_stage()


## Şu anki yolun seçenekleri (henüz rotada olmayanlar).
func leg_options() -> Array:
	var legs := []
	for step in ROUTE_PLAN:
		if step.has("leg"):
			legs.append(step["leg"])
	var leg_i := clampi(legs.size() - _remaining_legs(), 0, legs.size() - 1)
	var opts := []
	for id in legs[leg_i]:
		if not route.has(id) and opts.size() < 2:
			opts.append(id)
	if opts.is_empty():
		opts.append(legs[leg_i][0])
	return opts


func _remaining_legs() -> int:
	var n := 0
	for i in range(stage_index, route.size()):
		if route[i] == "?":
			n += 1
	return n


func cur() -> Dictionary:
	return stage_info(route[stage_index] if stage_index < route.size() else "son")


func stage_info(id: String) -> Dictionary:
	for s in STAGES:
		if s["id"] == id:
			return s
	return STAGES[0]


func visited(id: String) -> bool:
	return route.slice(0, stage_index).has(id)


## Kötü gün "telaşlı" ise oyun biraz hızlı akar.
func time_base() -> float:
	return 1.2 if modifier == "telasli" else 1.0


## Bölüm bitince madalyalar: ölmeden, süre hedefi, 3 yonca.
func award_medals(id: String, t: float, par: float, clovers_got: int) -> void:
	last_medals = [stage_deaths == 0, t <= par, clovers_got >= 3]
	var old: Array = medals.get(id, [false, false, false])
	new_medals = []
	for i in 3:
		new_medals.append(last_medals[i] and not old[i])
		old[i] = old[i] or last_medals[i]
	medals[id] = old
	save()


func medal_count() -> int:
	var n := 0
	for k in medals:
		for m in medals[k]:
			if m:
				n += 1
	return n


func retry_stage() -> void:
	charms = charms_snapshot.duplicate()
	change(load("res://scripts/stage.gd"))


## Bölüm bitişinde çağrılır: bölüm süresini rekorla karşılaştırır.
func add_clock(minutes: float) -> void:
	clock += minutes


static func fmt_clock(m: float) -> String:
	var mm := int(m) % (24 * 60)
	return "%02d:%02d" % [mm / 60, mm % 60]


func record_stage_time(id: String, t: float) -> void:
	last_stage_time = t
	last_stage_record = not stage_best.has(id) or t < float(stage_best[id])
	if last_stage_record:
		stage_best[id] = t


static func fmt_time(t: float) -> String:
	if t < 0.0:
		return "--:--"
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	return "%d:%04.1f" % [m, s]


func stage_cleared() -> void:
	stage_index += 1
	if mode != "tek":
		lives = mini(lives + (2 if has_charm("para") else 1), MAX_LIVES)
	if stage_index >= route.size():
		clear_run()
		if admin_run:
			change(load("res://scripts/ending.gd"))
			return
		wins += 1
		if mode == "tek":
			tek_wins += 1
		if best_run < 0 or run_deaths < best_run:
			best_run = run_deaths
		last_run_record = best_time < 0.0 or run_time < best_time
		if last_run_record:
			best_time = run_time
		save()
		change(load("res://scripts/ending.gd"))
	else:
		change(load("res://scripts/charm_select.gd"))


# ---------------------------------------------------------------- ölüm & tılsım

# ---------------------------------------------------------------- yarım kalan tur

## Her bölüm başında tur durumunu kaydeder; oyun kapansa da "Devam Et" ile sürer.
func save_run() -> void:
	if shot != "":
		return
	var f := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"mode": mode, "modifier": modifier, "route": route, "stage_index": stage_index,
		"charms": charms_snapshot, "lives": lives, "clock": clock, "run_deaths": run_deaths, "run_time": run_time, "run_log": run_log}))


func clear_run() -> void:
	if FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(RUN_PATH)


func has_saved_run() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func continue_run() -> void:
	var f := FileAccess.open(RUN_PATH, FileAccess.READ)
	if f == null:
		new_run()
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("route")) != TYPE_ARRAY:
		clear_run()
		new_run()
		return
	mode = str(d.get("mode", "normal")) if MODES.has(str(d.get("mode", ""))) else "normal"
	modifier = str(d.get("modifier", ""))
	if modifier != "" and not MODIFIERS.has(modifier):
		modifier = ""
	route = d["route"]
	stage_index = clampi(int(d.get("stage_index", 0)), 0, route.size() - 1)
	charms = {}
	var ch = d.get("charms", {})
	if typeof(ch) == TYPE_DICTIONARY:
		for k in ch:
			if CHARMS.has(k):
				charms[k] = int(ch[k])
	lives = maxi(1, int(d.get("lives", START_LIVES)))
	clock = float(d.get("clock", 450.0))
	run_deaths = int(d.get("run_deaths", 0))
	run_time = float(d.get("run_time", 0.0))
	run_log = {}
	var rl = d.get("run_log", {})
	if typeof(rl) == TYPE_DICTIONARY:
		for k in rl:
			run_log[k] = int(rl[k])
	game_over = false
	admin_run = false
	last_stage_time = -1.0
	after_charm()


func register_death(id: String) -> bool:
	var is_new := int(album.get(id, 0)) == 0
	var before := unlocked_count()
	album[id] = int(album.get(id, 0)) + 1
	total_deaths += 1
	run_deaths += 1
	run_log[id] = int(run_log.get(id, 0)) + 1
	stage_deaths += 1
	add_clock(DEATH_MINUTES)
	just_unlocked = []
	for u in UNLOCKS:
		if int(u["need"]) > before and int(u["need"]) <= unlocked_count():
			just_unlocked.append(u)
	# sigorta: can gitmez. Tekrar denemede geri gelmesin diye anlık görüntüden de düşülür.
	insured = has_charm("sigorta")
	if insured:
		charms["sigorta"] = int(charms["sigorta"]) - 1
		charms_snapshot["sigorta"] = maxi(0, int(charms_snapshot.get("sigorta", 0)) - 1)
		lives += 1
	lives -= 1
	game_over = lives <= 0
	if game_over:
		games_over += 1
		clear_run()
	save()
	return is_new


func stage_id() -> String:
	return route[stage_index] if stage_index < route.size() else "son"


func stage_pos(id: String) -> int:
	for i in STAGES.size():
		if STAGES[i]["id"] == id:
			return i
	return -1


func unlocked_count() -> int:
	var n := 0
	for id in DEATHS:
		if int(album.get(id, 0)) > 0:
			n += 1
	return n


## Hikâye eşyaları: takım elbise (mağazadan sonra), tektaş (kuyumcudan sonra), buket (çiçekçiden sonra).
func has_suit() -> bool:
	return visited("magaza")


func has_ring() -> bool:
	return visited("kuyumcu")


func has_bouquet() -> bool:
	return visited("cicekci")


## {jump} gibi yer tutucuları güncel tuş adlarıyla doldurur.
func fill_keys(text: String) -> String:
	for a in BINDABLE:
		text = text.replace("{%s}" % a, label(a))
	return text


func is_unlocked(id: String) -> bool:
	for u in UNLOCKS:
		if u["id"] == id:
			return unlocked_count() >= int(u["need"])
	return true


func unlock_name(u: Dictionary) -> String:
	if u["type"] == "charm":
		return "Tılsım: " + str(CHARMS[u["id"]]["n"])
	return str(u["n"])


func has_charm(id: String) -> bool:
	return int(charms.get(id, 0)) > 0


func add_charm(id: String) -> void:
	charms[id] = int(charms.get(id, 0)) + 1


func use_charm(cat: String) -> String:
	if cat == "uyku" or cat == "kozmik":
		return ""
	for id in charms:
		if int(charms[id]) > 0 and cat in CHARMS[id]["c"]:
			charms[id] = int(charms[id]) - 1
			return id
	if has_charm("nazar"):
		charms["nazar"] = int(charms["nazar"]) - 1
		return "nazar"
	return ""


func most_common_death() -> String:
	var best := ""
	var n := 0
	for id in run_log:
		if int(run_log[id]) > n:
			n = int(run_log[id])
			best = id
	return best


# ---------------------------------------------------------------- ekran görüntüsü (test)

func _do_shot() -> void:
	var parts := shot.split("@")
	var what := parts[0]
	var delay := 2.5
	if parts.size() > 1:
		delay = float(parts[1])
	route = ["yatak", "apartman", "sokak", "magaza", "pazar", "park", "kuyumcu", "metro", "cicekci", "kopru", "son"]
	clock = 700.0
	if what.begins_with("stage"):
		stage_index = int(what.substr(5))
		lives = 3
		charms = {"kask": 1, "biskuvi": 2, "kahve": 1}
		run_deaths = 3
		start_stage()
	elif what == "charm":
		stage_index = 2
		charms = {"kask": 1}
		change(load("res://scripts/charm_select.gd"))
	elif what == "album":
		album = {"piyano": 2, "tabure": 5, "lego": 1, "kaz": 3, "teyze": 1, "gokta": 1}
		goto_album()
	elif what == "ending":
		stage_index = route.size() - 1
		run_deaths = 14
		run_log = {"tabure": 4, "kaz": 3}
		change(load("res://scripts/ending.gd"))
	elif what == "map":
		new_run("normal")
		stage_index = 2
		route[2] = "?"
		change(load("res://scripts/route_map.gd"))
	elif what == "wardrobe":
		album = {"piyano": 2, "tabure": 5, "lego": 1, "kaz": 3, "teyze": 1, "gokta": 1, "muz": 1, "kedi": 1, "olta": 2}
		goto_wardrobe()
	elif what == "pause":
		stage_index = 2
		start_stage()
	elif what == "settings":
		goto_title()
		open_settings(current)
	elif what == "controls":
		goto_title()
		current.add_child(load("res://scripts/controls.gd").new())
	elif what == "death" or what == "gameover":
		stage_index = 2
		lives = 1 if what == "gameover" else 3
		start_stage()
	else:
		album = {"piyano": 2, "tabure": 5}
		goto_title()
	if debug_at != "" and current is Stage:
		await get_tree().process_frame
		var ax := -1.0
		if debug_at.is_valid_float():
			ax = float(debug_at)
		elif debug_at == "stealth" and current.stealth:
			ax = current.stealth.position.x + 200.0
		else:
			for rm in current.room_marks:
				if rm["kind"] == debug_at:
					ax = float(rm["x"]) + 20.0
					break
		if ax >= 0.0:
			current.player.position.x = ax
	await get_tree().create_timer(delay, true, false, true).timeout
	if what == "pause" and current is Stage:
		current.pause()
		await get_tree().create_timer(0.5, true, false, true).timeout
	if (what == "death" or what == "gameover") and current is Stage:
		current.hit_player("tabure", "squash")
		await get_tree().create_timer(2.6 if what == "death" else 3.6, true, false, true).timeout
	if DisplayServer.get_name() == "headless":
		print("SHOT ok (headless) ", what, " deaths=", run_deaths, " stage=", stage_index)
		get_tree().quit()
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_user_data_dir() + "/shot_" + what + ".png"
	img.save_png(path)
	print("SHOT ", path)
	get_tree().quit()
