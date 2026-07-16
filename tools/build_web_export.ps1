# Exporta Minas del Olvido a HTML con subset esencial del pack premium.
# Incluye copias .bytes en assets/premium_raw/ para que FileAccess lea PNG real en Web.
$ErrorActionPreference = "Stop"
$proj = "C:\Users\wilia\Desktop\MinasDelOlvido"
$park = "C:\Users\wilia\Desktop\_minas_assets_park_temp"
$godot = "C:\Users\wilia\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe"
$outDir = "$proj\build\web"
$outHtml = "$outDir\index.html"
$premFull = "$proj\assets\premium"
$premPark = "$park\assets_premium_full"
$premSlim = "$proj\assets\premium"
$premRaw = "$proj\assets\premium_raw"

function Stop-Godot {
    Get-Process | Where-Object { $_.ProcessName -like "Godot*" } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}

function Ensure-Dir($p) {
    New-Item -ItemType Directory -Force -Path $p | Out-Null
}

function Copy-IfExists($src, $dst) {
    if (Test-Path -LiteralPath $src) {
        $parent = Split-Path $dst -Parent
        Ensure-Dir $parent
        Copy-Item -LiteralPath $src -Destination $dst -Force
        return $true
    }
    return $false
}

function Copy-RawBytes($srcPng, $relUnderPremium) {
    ## Copia PNG como .bytes bajo premium_raw (sin import de Godot; va al PCK via include_filter)
    if (-not (Test-Path -LiteralPath $srcPng)) { return $false }
    $rel = $relUnderPremium -replace '\\', '/'
    if ($rel.EndsWith('.png')) {
        $rel = $rel.Substring(0, $rel.Length - 4) + '.bytes'
    } elseif (-not $rel.EndsWith('.bytes')) {
        $rel = $rel + '.bytes'
    }
    $dst = Join-Path $premRaw ($rel -replace '/', [IO.Path]::DirectorySeparatorChar)
    Ensure-Dir (Split-Path $dst -Parent)
    Copy-Item -LiteralPath $srcPng -Destination $dst -Force
    return $true
}

Write-Host "=== Stop Godot ==="
Stop-Godot

# Si premium ya esta parked de un intento anterior, restaurar primero
if ((-not (Test-Path $premFull)) -and (Test-Path $premPark)) {
    Write-Host "Restaurando premium full desde park..."
    Move-Item -LiteralPath $premPark -Destination $premFull -Force
}

if (-not (Test-Path $premFull)) {
    Write-Host "ERROR: no hay assets/premium"
    exit 1
}

Write-Host "=== Park full premium + build slim + raw bytes ==="
Ensure-Dir $park
if (Test-Path $premPark) { Remove-Item $premPark -Recurse -Force }
Move-Item -LiteralPath $premFull -Destination $premPark -Force
Ensure-Dir $premSlim
if (Test-Path $premRaw) { Remove-Item $premRaw -Recurse -Force }
Ensure-Dir $premRaw

$copied = 0
$rawCopied = 0
$srcRoot = $premPark

function Add-Asset($rel) {
    $script:copied += 0
    $src = Join-Path $srcRoot $rel
    $dst = Join-Path $premSlim $rel
    if (Copy-IfExists $src $dst) {
        $script:copied++
        if (Copy-RawBytes $src $rel) { $script:rawCopied++ }
        return $true
    }
    return $false
}

# UI basica
foreach ($f in @(
    "Heart.png", "Heart2.png", "Inventory_Back.png", "Inventory_Back14.png",
    "Mana.png", "Star_0.png", "Star_1.png"
)) { Add-Asset $f | Out-Null }

# Items UI / hotbar / inventarios / crafteo (IDs del catalogo PremiumCatalog.ITEM_ICONS)
$itemIds = @(
    1, 2, 3, 4, 5, 8, 9, 10, 11, 12, 13, 14, 19, 20, 21, 22, 23, 28, 29, 32, 33, 34, 35, 36,
    46, 48, 50, 53, 54, 57, 73, 75, 80, 81, 82, 83, 85, 89, 90, 91, 93, 94, 102, 116, 117,
    121, 129, 131, 148, 158, 167, 169, 170, 172, 173, 174, 175, 177, 178, 179, 180, 181, 182,
    192, 221, 224, 225, 231, 232, 282, 293, 525, 531, 593, 699, 700, 701, 703, 704, 705, 706,
    849, 880, 965, 1030, 1222, 1236, 1257, 2322, 3000, 3111, 3349, 3508, 3509, 3521, 3532
)
foreach ($id in $itemIds) { Add-Asset ("Item_$id.png") | Out-Null }

# Tiles de bloques (BLOCK_TO_TILE_ID)
$tileIds = @(
    0, 1, 2, 6, 7, 8, 9, 19, 22, 23, 25, 30, 37, 53, 56, 57, 58, 59, 60,
    147, 151, 161, 166, 167, 168, 169, 204
)
foreach ($id in $tileIds) { Add-Asset ("Tiles_$id.png") | Out-Null }

# Paredes de cueva
foreach ($id in @(1, 2, 8, 13, 14, 15)) { Add-Asset ("Wall_$id.png") | Out-Null }

# Fondos parallax
foreach ($id in @(0, 1, 50, 53, 55, 56, 57, 90, 91, 92, 93)) {
    Add-Asset ("Background_$id.png") | Out-Null
}

# Nubes / sol / luna
for ($i = 0; $i -le 15; $i++) { Add-Asset ("Cloud_$i.png") | Out-Null }
foreach ($f in @("Moon_0.png", "Moon_1.png", "Moon_2.png", "Sun.png")) {
    Add-Asset $f | Out-Null
}

# NPCs ciudad
$npcDir = Join-Path $srcRoot "TownNPCs"
if (Test-Path $npcDir) {
    Get-ChildItem $npcDir -Filter "*.png" | ForEach-Object {
        $rel = "TownNPCs\$($_.Name)"
        Add-Asset $rel | Out-Null
    }
}

# Enemigos NPC sheets
foreach ($id in @(1, 2, 3, 7, 21, 24, 49)) { Add-Asset ("NPC_$id.png") | Out-Null }

# Splash / fondos extra
foreach ($rel in @(
    "SplashScreens\Splash_9_0.png",
    "Backgrounds\Underworld 0.png"
)) { Add-Asset $rel | Out-Null }

Write-Host "Slim premium files copied: $copied"
Write-Host "Raw .bytes for web: $rawCopied"
$slimSize = (Get-ChildItem $premSlim -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
$rawSize = (Get-ChildItem $premRaw -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
Write-Host ("Slim size: {0:N2} MB | Raw size: {1:N2} MB" -f ($slimSize / 1MB), ($rawSize / 1MB))

# Park other heavy folders if present (no necesarios en web si trees/ ya estÃ¡)
$extraPark = @(
    @{ Rel = "assets\PixelFlush - Pixel Tree Mega Pack"; Park = "$park\PixelFlush" },
    @{ Rel = "assets\World Atlas"; Park = "$park\WorldAtlas" }
)
foreach ($e in $extraPark) {
    $src = Join-Path $proj $e.Rel
    if (Test-Path -LiteralPath $src) {
        if (Test-Path $e.Park) { Remove-Item $e.Park -Recurse -Force }
        Move-Item -LiteralPath $src -Destination $e.Park -Force
        Write-Host "Parked $($e.Rel)"
    }
}

# export presets: all_resources + include raw bytes (no-import)
$presets = @"
[preset.0]

name="Web"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="assets/premium_raw/*"
exclude_filter="*.aseprite, *.gif, build/*"
export_path="build/web/index.html"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include="<meta name=`"theme-color`" content=`"#1a0d24`" /><meta name=`"mobile-web-app-capable`" content=`"yes`" /><meta name=`"apple-mobile-web-app-capable`" content=`"yes`" /><meta name=`"apple-mobile-web-app-title`" content=`"Minas del Olvido`" />"
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=true
progressive_web_app/ensure_cross_origin_isolation_headers=false
progressive_web_app/offline_page=""
progressive_web_app/display=1
progressive_web_app/orientation=0
progressive_web_app/icon_144x144="res://assets/ui/pwa/icon_144.png"
progressive_web_app/icon_180x180="res://assets/ui/pwa/icon_180.png"
progressive_web_app/icon_512x512="res://assets/ui/pwa/icon_512.png"
progressive_web_app/background_color=Color(0.10, 0.05, 0.14, 1)
threads/emscripten_pool_size=8
threads/godot_pool_size=4
"@
[System.IO.File]::WriteAllText("$proj\export_presets.cfg", $presets, [System.Text.UTF8Encoding]::new($false))

Ensure-Dir $outDir

Write-Host "=== EXPORT WEB ==="
& $godot --path $proj --headless --export-release "Web" $outHtml 2>&1 | Tee-Object "$env:TEMP\godot_web_export_assets.log"
$exitCode = $LASTEXITCODE
Write-Host "export exit=$exitCode"

Write-Host "=== RESTORE full premium + packs ==="
# Remove slim and restore full
if (Test-Path $premSlim) { Remove-Item $premSlim -Recurse -Force }
if (Test-Path $premPark) {
    Move-Item -LiteralPath $premPark -Destination $premFull -Force
    Write-Host "Restored full premium"
}
# Mantener premium_raw para que el PCK y el editor sigan resolviendo .bytes
# (son solo ~pocos MB del slim)
foreach ($e in $extraPark) {
    $src = Join-Path $proj $e.Rel
    if ((Test-Path $e.Park) -and -not (Test-Path -LiteralPath $src)) {
        Move-Item -LiteralPath $e.Park -Destination $src -Force
        Write-Host "Restored $($e.Rel)"
    }
}

if (Test-Path $outHtml) {
    Write-Host "SUCCESS: $outHtml"
    # Reemplazar splash por defecto de Godot (logo GODOT) por el del juego
    $splash = Join-Path $proj "assets\ui\loading_splash.png"
    if (Test-Path $splash) {
        Copy-Item -LiteralPath $splash -Destination (Join-Path $outDir "index.png") -Force
        Copy-Item -LiteralPath $splash -Destination (Join-Path $outDir "splash-minas.png") -Force
        Write-Host "Applied custom loading splash"
    }

    # Iconos web del juego (reemplazan iconos Godot del export)
    $iconSrc = Join-Path $proj "assets\ui\web_icons"
    if (Test-Path $iconSrc) {
        foreach ($pair in @(
            @{Src="favicon.ico"; Dst="favicon.ico"},
            @{Src="favicon-16x16.png"; Dst="favicon-16x16.png"},
            @{Src="favicon-32x32.png"; Dst="favicon-32x32.png"},
            @{Src="favicon-48x48.png"; Dst="favicon-48x48.png"},
            @{Src="apple-touch-icon.png"; Dst="apple-touch-icon.png"},
            @{Src="icon-192x192.png"; Dst="icon-192x192.png"},
            @{Src="icon-512x512.png"; Dst="icon-512x512.png"},
            @{Src="index.icon.png"; Dst="index.icon.png"},
            @{Src="index.apple-touch-icon.png"; Dst="index.apple-touch-icon.png"},
            @{Src="index.144x144.png"; Dst="index.144x144.png"},
            @{Src="index.180x180.png"; Dst="index.180x180.png"},
            @{Src="index.192x192.png"; Dst="index.192x192.png"},
            @{Src="index.512x512.png"; Dst="index.512x512.png"}
        )) {
            $s = Join-Path $iconSrc $pair.Src
            if (Test-Path $s) { Copy-Item $s (Join-Path $outDir $pair.Dst) -Force }
        }
        Write-Host "Applied game web icons"
    }
    # Post-proceso HTML: loader sin imagen (evita logo Godot cacheado)
    $postHtml = Join-Path $proj "tools\post_process_web_html.ps1"
    if (Test-Path $postHtml) {
        & $postHtml -OutDir $outDir
    }
    Get-ChildItem $outDir | Format-Table Name, @{N = 'MB'; E = { [math]::Round($_.Length / 1MB, 2) } } -AutoSize
    # Verify raw bytes in pck
    $pckText = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes("$outDir\index.pck"))
    foreach ($c in @("Tiles_0.bytes", "Item_1.bytes", "Wall_1.bytes", "Background_50.bytes", "status_panel_shell", "player_idle")) {
        Write-Host ("PCK has {0}: {1}" -f $c, $pckText.Contains($c))
    }
    @"
@echo off
cd /d "%~dp0"
echo Minas del Olvido HTML - http://localhost:8080
python -m http.server 8080
"@ | Set-Content "$outDir\JUGAR.bat" -Encoding ASCII
    exit 0
} else {
    Write-Host "FAILED"
    Get-Content "$env:TEMP\godot_web_export_assets.log" -Tail 40
    exit 2
}
