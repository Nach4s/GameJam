# Сохранить рабочую сборку: builds/<дата-время>/ + zip для itch.io (index.html в корне архива).
#   powershell -ExecutionPolicy Bypass -File tools/snapshot.ps1 [-Label "slice1"]
param([string]$Label = "")
$ErrorActionPreference = "Stop"
$game = Split-Path -Parent $PSScriptRoot
$stamp = Get-Date -Format "yyyy-MM-dd_HHmm"
$name = if ($Label) { "$stamp`_$Label" } else { $stamp }
$out = Join-Path (Split-Path -Parent $game) "builds\$name"
New-Item -ItemType Directory -Force $out | Out-Null
foreach ($item in @("index.html", "main.js", "src", "story", "engine", "img", "audio", "backdrops")) {
  $p = Join-Path $game $item
  if (Test-Path $p) { Copy-Item $p -Destination $out -Recurse -Force }
}
Get-ChildItem (Join-Path $out "backdrops") -Filter "*.brief.json" -ErrorAction SilentlyContinue | Remove-Item -Force
$zip = "$out.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip
"snapshot: $out"
"zip:      $zip  ($([math]::Round((Get-Item $zip).Length / 1MB, 2)) MB)"
