param(
    [string]$Source = 'ic_snake.png',
    [string]$Name = 'ic_snake'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$res = Join-Path $root 'android\app\src\main\res'
$manifest = Join-Path $root 'android\app\src\main\AndroidManifest.xml'
if (-not (Test-Path $res)) { throw "Не найдена папка $res" }

# ищем исходник: как путь, в корне или по имени по всему проекту (берём самый большой файл)
$src = $Source
if (-not (Test-Path $src)) { $src = Join-Path $root $Source }
if (-not (Test-Path $src)) {
    $found = Get-ChildItem $root -Recurse -Filter ([IO.Path]::GetFileName($Source)) -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\(build|dist|node_modules)\\' } | Sort-Object Length -Descending | Select-Object -First 1
    if ($found) { $src = $found.FullName }
}
if (-not (Test-Path $src)) { throw "Не найден файл иконки: $Source" }
Write-Host "Исходная иконка: $src"

# прописываем иконку в манифест
if (Test-Path $manifest) {
    $text = [IO.File]::ReadAllText($manifest)
    if ($text -match 'android:icon="') { $text = $text -replace 'android:icon="@[^"]+"', "android:icon=`"@mipmap/$Name`"" }
    else { $text = $text -replace '<application', "<application android:icon=`"@mipmap/$Name`"" }
    if ($text -match 'android:roundIcon="') { $text = $text -replace 'android:roundIcon="@[^"]+"', "android:roundIcon=`"@mipmap/$Name`"" }
    [IO.File]::WriteAllText($manifest, $text, (New-Object Text.UTF8Encoding $false))
    Write-Host "Манифест: иконка = @mipmap/$Name"
}

# убираем адаптивные xml с таким же именем (они перекрывают PNG на Android 8+)
$backup = Join-Path $root 'android\icon-backup'
New-Item -ItemType Directory -Force $backup | Out-Null
foreach ($d in 'mipmap-anydpi-v26', 'mipmap-anydpi') {
    $p = Join-Path $res $d
    if (Test-Path $p) {
        Get-ChildItem $p -Filter "$Name.xml" | ForEach-Object { Move-Item $_.FullName (Join-Path $backup ($d + '_' + $_.Name)) -Force; Write-Host "Убран адаптивный файл: $d\$($_.Name)" }
    }
}

# читаем картинку в память, чтобы можно было перезаписывать сам файл
$ms = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($src))
$img = [System.Drawing.Image]::FromStream($ms)
$sizes = @{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96; 'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }
foreach ($kv in $sizes.GetEnumerator()) {
    $dir = Join-Path $res $kv.Key
    New-Item -ItemType Directory -Force $dir | Out-Null
    $px = $kv.Value
    $bmp = New-Object System.Drawing.Bitmap $px, $px
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.SmoothingMode = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)
    $scale = [Math]::Min($px / $img.Width, $px / $img.Height)
    $w = $img.Width * $scale; $h = $img.Height * $scale
    $g.DrawImage($img, ($px - $w) / 2, ($px - $h) / 2, $w, $h)
    $g.Dispose()
    Get-ChildItem $dir -Filter "$Name.*" -ErrorAction SilentlyContinue | Remove-Item -Force
    $bmp.Save((Join-Path $dir "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Готово: $($kv.Key) ($px px)"
}
$img.Dispose(); $ms.Dispose()
Write-Host 'Иконка обновлена. Запусти build-apk.ps1 и удали старое приложение с телефона перед установкой.'
