# Duman testi: tüm ekranları ve bölümleri headless çalıştırır, SCRIPT ERROR / çökme görürse hata verir.
# Kullanım:  powershell -ExecutionPolicy Bypass -File tools/smoke.ps1 [-Godot <yol>] [-Shots stage0,title]
param(
	[string]$Godot = "",
	[string[]]$Shots = @()
)

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot

if ($Godot -eq "") {
	$Godot = $env:GODOT
}
if ($Godot -eq "" -or -not (Test-Path $Godot)) {
	$pkg = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
	$cand = Get-ChildItem $pkg -Recurse -Filter "Godot_v4*_console.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($cand) { $Godot = $cand.FullName }
}
if ($Godot -eq "" -or -not (Test-Path $Godot)) {
	Write-Error "Godot bulunamadı. -Godot <yol> ver ya da GODOT ortam değişkenini ayarla."
	exit 2
}

if ($Shots.Count -eq 0) {
	$Shots = @()
	for ($i = 0; $i -le 10; $i++) { $Shots += "stage$i" }
	$Shots += @("title", "charm", "map", "album", "wardrobe", "pause", "settings", "controls", "ending", "death", "gameover")
}

$fail = 0
foreach ($s in $Shots) {
	$extra = @("--auto")
	if ($s -like "stage*") { $extra += "--god" }
	$out = & $Godot --headless --path $root -- @extra "--shot=$s" 2>&1 | Out-String
	$bad = ($LASTEXITCODE -ne 0) -or ($out -match "SCRIPT ERROR") -or ($out -match "Parse Error") -or -not ($out -match "SHOT ok")
	if ($bad) {
		$fail++
		Write-Host "FAIL  $s" -ForegroundColor Red
		($out -split "`n" | Where-Object { $_ -match "ERROR|error|at:" } | Select-Object -First 12) | ForEach-Object { Write-Host "      $_" }
	} else {
		Write-Host "ok    $s" -ForegroundColor Green
	}
}

Write-Host ""
if ($fail -gt 0) {
	Write-Host "$fail / $($Shots.Count) test başarısız" -ForegroundColor Red
	exit 1
}
Write-Host "Tüm testler geçti ($($Shots.Count))" -ForegroundColor Green
exit 0
