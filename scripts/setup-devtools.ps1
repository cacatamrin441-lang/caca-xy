# ============================================================================
#  setup-devtools.ps1 - Python + PHP + Terminal ala Termux (edisi tanpa game)
# ----------------------------------------------------------------------------
#  Dipasang otomatis tiap sesi RDP (input: devtools, default ya), SEBELUM
#  step Solver, supaya solver langsung bisa jalan tanpa install manual:
#    - Python 3.12 (C:\Python312) + pip + requests + Playwright + Chromium
#      + playwright-stealth (kebutuhan ASMR Solver)
#    - PHP 8.3 (C:\php) + ekstensi curl/openssl/mbstring/fileinfo/gd/zip/
#      sqlite3/pdo_sqlite/intl/exif, php.ini siap pakai
#    - Terminal ala Termux: Termux asli adalah aplikasi Android, TIDAK bisa
#      dipasang di Windows. Penggantinya Git Bash (bash + curl + ssh + git,
#      perintah python/php langsung dikenali) + shortcut di Desktop, dan
#      Windows Terminal kalau winget tersedia.
#  Semua best-effort: satu gagal tidak mematikan sesi, hasil dicatat di
#  status (devtools) dan log. Lokasi C:\Python312 + C:\php sengaja di luar
#  toolcache supaya tidak ikut terhapus optimize-storage.
# ============================================================================
$XyTag = 'XyRDP:devtools'
. "$PSScriptRoot/lib-common.ps1"

if ($env:DEVTOOLS -and @('tidak', '0', 'false', 'no', 'off') -contains $env:DEVTOOLS.Trim().ToLower()) {
  Log 'Devtools dimatikan oleh input (devtools=tidak) - lewati.'
  exit 0
}

$res = [ordered]@{ python = 'gagal'; pip_packages = 'gagal'; playwright_chromium = 'gagal'; php = 'gagal'; terminal = 'gagal' }

function Add-MachinePath([string]$Dir) {
  try {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    if ($machine -and ($machine -split ';') -notcontains $Dir) {
      [Environment]::SetEnvironmentVariable('Path', ($machine.TrimEnd(';') + ';' + $Dir), 'Machine')
    }
  } catch { Log "  PATH machine gagal ditambah $Dir : $($_.Exception.Message)" }
  if (($env:Path -split ';') -notcontains $Dir) { $env:Path = $env:Path.TrimEnd(';') + ';' + $Dir }
}

function Get-ToolVersion([string]$Exe, [string[]]$VerArgs) {
  try {
    $out = & $Exe @VerArgs 2>&1 | Select-Object -First 1
    if ($out) { return "$out".Trim() }
  } catch {}
  return $null
}

# ---------------- Python 3.12 ----------------
$pyExe = 'C:\Python312\python.exe'
try {
  if (-not (Test-Path $pyExe)) {
    $pyInstaller = Join-Path $env:TEMP 'python-3.12.8-amd64.exe'
    Log 'Mengunduh Python 3.12.8 dari python.org...'
    & curl.exe -fL --retry 2 --connect-timeout 15 --max-time 300 -sS 'https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe' -o $pyInstaller
    if (-not (Test-Path $pyInstaller) -or (Get-Item $pyInstaller).Length -lt 10000000) { throw 'unduhan Python gagal / terlalu kecil' }
    Log 'Memasang Python ke C:\Python312 (semua user, masuk PATH)...'
    $p = Start-Process -FilePath $pyInstaller -ArgumentList '/quiet InstallAllUsers=1 TargetDir=C:\Python312 PrependPath=1 Include_pip=1 Include_launcher=1 Include_test=0' -Wait -PassThru -WindowStyle Hidden
    Log "  installer Python exit=$($p.ExitCode)"
  } else {
    Log 'Python sudah ada di C:\Python312'
  }
  Add-MachinePath 'C:\Python312'
  Add-MachinePath 'C:\Python312\Scripts'
  $pyVer = Get-ToolVersion $pyExe @('--version')
  if ($pyVer) { $res.python = $pyVer; Log "Python OK: $pyVer" } else { Log 'Python TIDAK terverifikasi (python.exe tidak menjawab)' }
} catch { Log "Python gagal: $($_.Exception.Message)" }

# Paket pip kebutuhan solver (best-effort, tidak memblokir PHP/terminal)
if (Test-Path $pyExe) {
  try {
    Log 'Memasang paket pip: requests + playwright + playwright-stealth...'
    & $pyExe -m pip install --upgrade pip requests playwright playwright-stealth 2>&1 | Select-Object -Last 3 | ForEach-Object { Log "  pip: $_" }
    if ($LASTEXITCODE -eq 0) { $res.pip_packages = 'ok' } else { Log "  pip exit=$LASTEXITCODE" }
  } catch { Log "pip gagal: $($_.Exception.Message)" }
  try {
    Log 'Memasang Chromium untuk Playwright (bisa beberapa menit)...'
    & $pyExe -m playwright install chromium 2>&1 | Select-Object -Last 3 | ForEach-Object { Log "  playwright: $_" }
    if ($LASTEXITCODE -eq 0) { $res.playwright_chromium = 'ok'; Log 'Playwright Chromium OK' } else { Log "  playwright install exit=$LASTEXITCODE" }
  } catch { Log "Playwright Chromium gagal: $($_.Exception.Message)" }
}

# ---------------- PHP 8.3 ----------------
$phpExe = 'C:\php\php.exe'
try {
  if (-not (Test-Path $phpExe)) {
    # Versi 8.3 terbaru dari releases.json resmi, fallback pin arsip.
    $phpZipName = 'php-8.3.14-Win32-vs16-x64.zip'
    $phpUrl = "https://windows.php.net/downloads/releases/archives/$phpZipName"
    try {
      $rel = Invoke-RestMethod -Uri 'https://downloads.php.net/~windows/releases/releases.json' -TimeoutSec 20
      $latest = $rel.'8.3'.'ts-vs16-x64'.zip.path
      if ($latest) { $phpZipName = $latest; $phpUrl = "https://windows.php.net/downloads/releases/$phpZipName" }
    } catch { Log "  releases.json PHP tidak terbaca, pakai pin $phpZipName" }
    $phpZip = Join-Path $env:TEMP $phpZipName
    Log "Mengunduh PHP ($phpZipName) dari windows.php.net..."
    & curl.exe -fL --retry 2 --connect-timeout 15 --max-time 300 -sS $phpUrl -o $phpZip
    if (-not (Test-Path $phpZip) -or (Get-Item $phpZip).Length -lt 10000000) { throw 'unduhan PHP gagal / terlalu kecil' }
    New-Item -ItemType Directory -Path 'C:\php' -Force | Out-Null
    Expand-Archive -Path $phpZip -DestinationPath 'C:\php' -Force
  } else {
    Log 'PHP sudah ada di C:\php'
  }
  # php.ini siap pakai + ekstensi umum script bot
  $iniSrc = 'C:\php\php.ini-production'
  $iniDst = 'C:\php\php.ini'
  if ((Test-Path $iniSrc) -and -not (Test-Path $iniDst)) { Copy-Item $iniSrc $iniDst -Force }
  if (Test-Path $iniDst) {
    $ini = Get-Content $iniDst -Raw
    $ini = $ini -replace '(?m)^;extension_dir = "ext"', 'extension_dir = "ext"'
    foreach ($ext in @('curl', 'openssl', 'mbstring', 'fileinfo', 'gd', 'zip', 'sqlite3', 'pdo_sqlite', 'intl', 'exif')) {
      $ini = $ini -replace "(?m)^;extension=$ext\s*$", "extension=$ext"
    }
    Set-Content -Path $iniDst -Value $ini -Encoding ASCII -Force
  }
  Add-MachinePath 'C:\php'
  $phpVer = Get-ToolVersion $phpExe @('-v')
  if ($phpVer) { $res.php = $phpVer; Log "PHP OK: $phpVer" } else { Log 'PHP TIDAK terverifikasi (php.exe tidak menjawab)' }
} catch { Log "PHP gagal: $($_.Exception.Message)" }

# ---------------- Terminal ala Termux (Git Bash) ----------------
try {
  $bashExe = $null
  foreach ($cand in @('C:\Program Files\Git\bin\bash.exe', 'C:\Program Files (x86)\Git\bin\bash.exe')) {
    if (Test-Path $cand) { $bashExe = $cand; break }
  }
  if (-not $bashExe) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($winget) {
      Log 'Git Bash belum ada, memasang Git dari winget...'
      & $winget.Source install --id Git.Git -e --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
      if (Test-Path 'C:\Program Files\Git\bin\bash.exe') { $bashExe = 'C:\Program Files\Git\bin\bash.exe' }
    }
  }
  # Windows Terminal (opsional, hanya kalau winget ada; Server sering tidak punya)
  $wt = Get-Command wt.exe -ErrorAction SilentlyContinue
  if (-not $wt) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($winget) {
      try {
        & $winget.Source install --id Microsoft.WindowsTerminal -e --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
        $wt = Get-Command wt.exe -ErrorAction SilentlyContinue
      } catch {}
    }
  }
  if ($bashExe) {
    $desktop = 'C:\Users\Public\Desktop'
    New-Item -ItemType Directory -Path $desktop -Force | Out-Null
    $wsh = New-Object -ComObject WScript.Shell
    $lnk = $wsh.CreateShortcut((Join-Path $desktop 'Terminal (ala Termux).lnk'))
    $lnk.TargetPath = $bashExe
    $lnk.Arguments = '--login -i'
    $lnk.WorkingDirectory = 'C:\Persist'
    $lnk.Description = 'Git Bash - terminal ala Termux (python, php, curl, git, ssh langsung jalan)'
    $lnk.Save()
    $res.terminal = if ($wt) { 'Git Bash + Windows Terminal' } else { 'Git Bash' }
    Log "Terminal ala Termux OK: $bashExe (shortcut di Desktop)"
  } else {
    Log 'Git Bash tidak ditemukan dan tidak bisa dipasang - terminal ala Termux dilewati'
  }
} catch { Log "Terminal gagal: $($_.Exception.Message)" }

Update-Status @{ devtools = $res } | Out-Null
Log "SELESAI devtools: python=$($res.python) | pip=$($res.pip_packages) | chromium=$($res.playwright_chromium) | php=$($res.php) | terminal=$($res.terminal)"
exit 0
