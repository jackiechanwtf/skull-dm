@echo off
setlocal
cd /d "%~dp0"
if not exist tools\lune.exe (
  echo Run setup.bat first.
  pause
  exit /b 1
)
if not "%~1"=="" (
  tools\lune.exe run scripts/export-map.luau %*
  pause
  exit /b
)
echo Save your place in Studio first (Ctrl+S).
tools\lune.exe run scripts/export-map.luau
echo.
set "NAMES="
set /p "NAMES=Districts to save (example: Bank Park, empty = nothing): "
if defined NAMES tools\lune.exe run scripts/export-map.luau %NAMES%
pause
