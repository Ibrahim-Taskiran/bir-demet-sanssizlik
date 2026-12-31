# Ekran görüntüsü alır (pencere ekran dışında açılır) ve verilen klasöre kopyalar.
# Kullanım: powershell -File tools/shots.ps1 -Out <klasör> stage1 stage5@6 ending@14
[CmdletBinding(PositionalBinding = $false)]
param(
	[string]$Out = "",
	[string]$Godot = "",
	[string]$At = "",
	[Parameter(ValueFromRemainingArguments = $true)][string[]]$Shots
)
# Godot yolu UTF-8 yazar; "ş/ı" içeren klasör adı bozulmasın
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = Split-Path -Parent $PSScriptRoot
if ($Godot -eq "") { $Godot = $env:GODOT }
if ($Godot -eq "" -or -not (Test-Path $Godot)) {
	$pkg = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
	$cand = Get-ChildItem $pkg -Recurse -Filter "Godot_v4*_console.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($cand) { $Godot = $cand.FullName }
}
if ($Out -eq "") { $Out = Join-Path $root "shots" }
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$list = @()
foreach ($item in $Shots) {
	if ($item) { $list += ($item -split ',') }
}
foreach ($s in $list) {
	$args2 = @("--path", $root, "--position", "-6000,-6000", "--", "--auto")
	if ($s -like "stage*") { $args2 += "--god" }
	if ($At -ne "") { $args2 += "--at=$At" }
	$args2 += "--shot=$s"
	$log = & $Godot @args2 2>&1 | Out-String
	$m = [regex]::Match($log, "SHOT (.+?\.png)")
	if ($m.Success) {
		$name = ($s -split "@")[0]
		$src = $m.Groups[1].Value.Trim()
		Copy-Item $src (Join-Path $Out "$name.png") -Force
		Write-Host "ok   $s -> $name.png"
	} else {
		Write-Host "FAIL $s"
		($log -split "`n" | Where-Object { $_ -match "ERROR" } | Select-Object -First 8) | ForEach-Object { Write-Host "     $_" }
	}
}
