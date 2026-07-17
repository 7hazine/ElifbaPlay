@echo off
REM ElifbaPlay quick run (Chrome)
set PATH=C:\flutter\bin;%PATH%
cd /d "%~dp0"
if exist windows (
  echo Windows platform aktif - Developer Mode gerekir.
  echo Yoksa: rename windows windows_disabled
)
if exist windows_disabled if not exist windows (
  echo Windows platform gecici kapali^(symlink icin^). Sadece web/Chrome.
)
flutter pub get
flutter run -d chrome --web-port=5173
