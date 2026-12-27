@echo off
cd /d "%~dp0"
if not exist tools\rojo.exe (
  echo Run setup.bat first.
  pause
  exit /b 1
)
echo CODE sync. Keep this window open while you work.
echo In Studio: Plugins - Rojo - Connect.
tools\rojo.exe serve default.project.json
pause
