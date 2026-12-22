@echo off
echo =====================================================================
echo  DeBunk / Attendance Alchemist - Optimized Release Builder
echo =====================================================================
echo.
echo Select build target:
echo   [1] Google Play App Bundle (AAB) - Minified, Shrunk, Obfuscated (Recommended for Play Store)
echo   [2] Split-per-ABI APKs - Lightweight per-architecture APKs (arm64, arm, x64)
echo   [3] Universal Single APK - Combined APK
echo.
set /p choice="Enter choice [1-3] (Default: 1): "

if "%choice%"=="" set choice=1

if "%choice%"=="1" (
    echo.
    echo [Building Optimized App Bundle (AAB)...]
    flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
    echo.
    echo Bundle location: build\app\outputs\bundle\release\app-release.aab
    echo Debug symbols:   build\app\outputs\symbols
)

if "%choice%"=="2" (
    echo.
    echo [Building Split-per-ABI APKs...]
    flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols
    echo.
    echo APKs location: build\app\outputs\flutter-apk\
    echo Debug symbols: build\app\outputs\symbols
)

if "%choice%"=="3" (
    echo.
    echo [Building Universal APK...]
    flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
    echo.
    echo APK location:  build\app\outputs\flutter-apk\app-release.apk
    echo Debug symbols: build\app\outputs\symbols
)

echo.
echo Done!
pause
