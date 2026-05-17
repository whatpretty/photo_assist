@echo off
cd /d D:\photo_assist
taskkill /F /IM java.exe 2>nul
timeout /t 2 /nobreak >nul
if exist build rmdir /s /q build
if exist android\.gradle rmdir /s /q android\.gradle
findstr /C:"kotlin.incremental=false" android\gradle.properties >nul
if errorlevel 1 echo kotlin.incremental=false>> android\gradle.properties
flutter clean
flutter build apk --release
if %errorlevel% == 0 (echo SUCCESS) else (echo FAILED)
pause