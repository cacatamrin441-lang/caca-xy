# Edisi TANPA GAME (2026-12-23)

Turunan `xyrdp-solver-persist` dengan instalasi game dihapus, supaya sesi
RDP fokus untuk Solver Server dan start lebih ringan.

## Yang dihapus
- Input workflow: `samp`, `samp_antiban`, `fps_boost`, `mumu`, `roblox`,
  `minecraft_java`, `minecraft_bedrock` (total inputs 25 -> 18).
- Step workflow: Boost FPS, GTA SA-MP/SilentPatch, Reset Anti-Ban SA-MP,
  Suite Game (Minecraft, Roblox, ETS 2, Blender, MEmu, FiveM),
  MuMu Player, XyDeskTools Gaming Hub.
- Script: `setup-games.ps1`, `setup-samp.ps1`, `setup-samp-antiban.ps1`,
  `setup-mumu.ps1`, `setup-roblox.ps1`, `setup-fps-boost.ps1`,
  `setup-tools-hub.ps1`, dan workflow `validate-dependencies.yml`.
- Runtime game lama di `setup-runtimes.ps1`: DirectX 9 + VC++ 2005/2008.
  VC++ 2010-2022 + .NET 3.5 tetap dipasang.

## Devtools otomatis (input `devtools`, default ya)
Step `Pasang Python + PHP + Terminal ala Termux` jalan sebelum Solver:
- Python 3.12 di `C:\Python312` + pip + requests + Playwright + Chromium +
  playwright-stealth (jadi ASMR Solver langsung bisa jalan tiap sesi).
- PHP 8.3 di `C:\php` + php.ini + ekstensi curl/openssl/mbstring/fileinfo/
  gd/zip/sqlite3/pdo_sqlite/intl/exif. `python` dan `php` masuk PATH.
- Termux asli adalah aplikasi Android, tidak bisa dipasang di Windows.
  Penggantinya Git Bash (bash/curl/ssh/git) + shortcut
  `Terminal (ala Termux)` di Desktop, plus Windows Terminal kalau winget ada.
Matikan dengan input `devtools: tidak` kalau mau start paling cepat.

## Yang tetap
RDP + Tailscale, Solver Server anti-reset (`C:\Persist\Solver`, port 8787),
checkpoint/persist + backup Google Drive, auto-renew, aplikasi ekstra
(Chrome, 7-Zip, dll), grafis Mesa3D software, Discord (opsional, default tidak).

Catatan: folder save game lama di `C:\Persist` tidak dihapus oleh patch ini,
hanya tidak ada lagi yang menginstal game-nya.

## Cara pakai
Salin **isi** folder ini ke root repo RDP-mu (bukan foldernya), lalu push.
File game yang sudah terlanjur ada di repo lama harus ikut dihapus, contoh
di Termux:

    git rm -f scripts/setup-games.ps1 scripts/setup-samp.ps1 \
      scripts/setup-samp-antiban.ps1 scripts/setup-mumu.ps1 \
      scripts/setup-roblox.ps1 scripts/setup-fps-boost.ps1 \
      scripts/setup-tools-hub.ps1 .github/workflows/validate-dependencies.yml
    git add -A && git commit -m "Edisi tanpa game" && git push

Jalankan sesi dari tab Actions. Dashboard lama yang masih mengirim input
game (samp/roblox/minecraft/dll) akan ditolak GitHub karena inputnya sudah
tidak ada.
