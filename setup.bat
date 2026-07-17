@echo off
REM ElifbaPlay — ilk kurulum (Windows)
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter bulunamadi. https://docs.flutter.dev/get-started/install/windows
  exit /b 1
)
flutter create . --project-name elifba_play --org com.elifba.play
flutter pub get
echo.
echo Hazir. Calistirmak icin: flutter run
echo Ses dosyalarini assets\audio altina eklemeyi unutmayin.
