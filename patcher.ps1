param(
    [ValidateSet("install", "uninstall")]
    [string]$Action = "install"
)

$ErrorActionPreference = "Stop"
$modDir = $PSScriptRoot
$pckPath = Join-Path $modDir "more_players_12p.pck"

$candidates = @(
    (Join-Path $modDir "Buckshot Roulette.exe"),
    (Join-Path (Split-Path -Parent $modDir) "Buckshot Roulette_windows\Buckshot Roulette.exe"),
    (Join-Path $modDir "Buckshot Roulette_windows\Buckshot Roulette.exe")
)

$exePath = $null
foreach ($c in $candidates) {
    if (Test-Path -LiteralPath $c) {
        $exePath = (Resolve-Path -LiteralPath $c).Path
        break
    }
}

if (-not $exePath) {
    throw "Не найден Buckshot Roulette.exe! Положите папку MorePlayersMod_12P в папку с игрой Buckshot Roulette."
}

$gameDir = Split-Path -Parent $exePath
$bakPath = "$exePath.bak"
$modsDir = Join-Path $gameDir "mods"
$installedPck = Join-Path $modsDir "more_players_12p.pck"

function Test-FileLocked([string]$PathToCheck) {
    try {
        $stream = [System.IO.File]::Open($PathToCheck, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        $stream.Close()
        return $false
    } catch {
        return $true
    }
}

$exeLocked = Test-FileLocked $exePath

if ($Action -eq "uninstall") {
    if ($exeLocked) {
        throw "Закройте запущенную игру Buckshot Roulette перед удалением мода и повторите попытку!"
    }
    if (Test-Path -LiteralPath $installedPck) {
        Remove-Item -LiteralPath $installedPck -Force
    }
    if (Test-Path -LiteralPath $bakPath) {
        Copy-Item -LiteralPath $bakPath -Destination $exePath -Force
        Write-Host "Оригинальный Buckshot Roulette.exe успешно восстановлен из резервной копии!" -ForegroundColor Green
    } else {
        Write-Host "Резервная копия .bak не найдена (мод еще не был установлен)." -ForegroundColor Yellow
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $pckPath)) {
    throw "Не найден файл more_players_12p.pck рядом с установщиком!"
}

New-Item -ItemType Directory -Path $modsDir -Force | Out-Null
Copy-Item -LiteralPath $pckPath -Destination $installedPck -Force

if ($exeLocked) {
    if (Test-Path -LiteralPath $bakPath) {
        Write-Host "Пакет мода ($installedPck) успешно обновлен!" -ForegroundColor Green
        Write-Host "Игра Buckshot Roulette сейчас запущена, поэтому загрузчик в .exe уже активен — просто перезапустите игру, чтобы обновление вступило в силу." -ForegroundColor Yellow
        exit 0
    } else {
        throw "Закройте запущенную игру Buckshot Roulette перед первой установкой мода и запустите Install_Mod.bat снова!"
    }
}

if (-not (Test-Path -LiteralPath $bakPath)) {
    Write-Host "[1/3] Создание резервной копии Buckshot Roulette.exe.bak..."
    Copy-Item -LiteralPath $exePath -Destination $bakPath -Force
} else {
    Write-Host "[1/3] Восстановление базового файла из .bak перед установкой обновления..."
    Copy-Item -LiteralPath $bakPath -Destination $exePath -Force
}

Write-Host "[2/3] Чтение пакета мода more_players_12p.pck..."
$pckBytes = [System.IO.File]::ReadAllBytes($pckPath)
$ms = New-Object System.IO.MemoryStream(,$pckBytes)
$br = New-Object System.IO.BinaryReader($ms)

$magic = [System.Text.Encoding]::ASCII.GetString($br.ReadBytes(4))
if ($magic -ne "GDPC") { throw "Некорректный заголовок more_players_12p.pck!" }
$null = $br.ReadBytes(20)
$modBase = [long]$br.ReadUInt64()
$null = $br.ReadBytes(64)
$modCount = $br.ReadUInt32()

$modFiles = @{}
for ($i = 0; $i -lt $modCount; $i++) {
    $plen = $br.ReadUInt32()
    $pstr = [System.Text.Encoding]::UTF8.GetString($br.ReadBytes($plen)).TrimEnd([char]0)
    $ofs = [long]$br.ReadUInt64()
    $sz = [int]$br.ReadUInt64()
    $md5 = $br.ReadBytes(16)
    $null = $br.ReadUInt32()
    $data = New-Object byte[] $sz
    [Array]::Copy($pckBytes, [int]($modBase + $ofs), $data, 0, $sz)
    $modFiles[$pstr] = @{ Data = $data; Md5 = $md5 }
}
$br.Close()

Write-Host "[3/3] Встраивание скриптов мода в Buckshot Roulette.exe..."
$fs = [System.IO.File]::Open($exePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite)
try {
    $ebr = New-Object System.IO.BinaryReader($fs)
    $ebw = New-Object System.IO.BinaryWriter($fs)

    $fs.Seek(-12, [System.IO.SeekOrigin]::End) | Out-Null
    $oldPckSize = [long]$ebr.ReadUInt64()
    $endMagic = [System.Text.Encoding]::ASCII.GetString($ebr.ReadBytes(4))
    if ($endMagic -ne "GDPC") { throw "Встроенный PCK не найден в конце Buckshot Roulette.exe!" }

    $pckStart = $fs.Length - 12 - $oldPckSize
    $fs.Seek($pckStart, [System.IO.SeekOrigin]::Begin) | Out-Null
    $startMagic = [System.Text.Encoding]::ASCII.GetString($ebr.ReadBytes(4))
    if ($startMagic -ne "GDPC") { throw "Смещение заголовка GDPC не совпало!" }

    $null = $ebr.ReadBytes(20)
    $exeFileBase = [long]$ebr.ReadUInt64()
    $null = $ebr.ReadBytes(64)
    $exeFileCount = $ebr.ReadUInt32()

    $patchSlots = @()
    for ($i = 0; $i -lt $exeFileCount; $i++) {
        $plen = $ebr.ReadUInt32()
        $pstr = [System.Text.Encoding]::UTF8.GetString($ebr.ReadBytes($plen)).TrimEnd([char]0)
        $recPos = $fs.Position
        $null = $ebr.ReadBytes(36)
        if ($modFiles.ContainsKey($pstr)) {
            $patchSlots += @{ Path = $pstr; RecPos = $recPos }
        }
    }

    # Remove old 12-byte embedded PCK footer and align to 16 bytes
    $appendPos = $fs.Length - 12
    $fs.SetLength($appendPos)
    if (($fs.Length % 16) -ne 0) {
        $pad = 16 - [int]($fs.Length % 16)
        $fs.Seek(0, [System.IO.SeekOrigin]::End) | Out-Null
        $ebw.Write((New-Object byte[] $pad))
    }

    foreach ($slot in $patchSlots) {
        $entry = $modFiles[$slot.Path]
        $data = [byte[]]$entry.Data
        $md5 = [byte[]]$entry.Md5

        if (($fs.Length % 16) -ne 0) {
            $pad = 16 - [int]($fs.Length % 16)
            $fs.Seek(0, [System.IO.SeekOrigin]::End) | Out-Null
            $ebw.Write((New-Object byte[] $pad))
        }

        $curPos = $fs.Length
        $relOfs = [uint64]($curPos - $exeFileBase)
        $fs.Seek(0, [System.IO.SeekOrigin]::End) | Out-Null
        $ebw.Write($data)

        $fs.Seek([long]$slot.RecPos, [System.IO.SeekOrigin]::Begin) | Out-Null
        $ebw.Write([uint64]$relOfs)
        $ebw.Write([uint64]$data.Length)
        $ebw.Write($md5)
    }

    $fs.Seek(0, [System.IO.SeekOrigin]::End) | Out-Null
    if (($fs.Length % 4) -ne 0) {
        $pad4 = 4 - [int]($fs.Length % 4)
        $ebw.Write((New-Object byte[] $pad4))
    }

    $newPckSize = [uint64]($fs.Length - $pckStart)
    $ebw.Write($newPckSize)
    $ebw.Write([System.Text.Encoding]::ASCII.GetBytes("GDPC"))
    $ebw.Flush()
} finally {
    $fs.Close()
}

Write-Host ("Мод на 12 игроков успешно установлен! Обновлено скриптов: " + $patchSlots.Count) -ForegroundColor Green
Write-Host ("Резервная копия оригинала: " + $bakPath) -ForegroundColor Cyan
