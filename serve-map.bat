@echo off
cd /d "%~dp0"
if not exist tools\rojo.exe (
  echo Run setup.bat first.
  pause
  exit /b 1
)
echo MAP sync: map\ files REPLACE the districts in the open place.
echo Read the list in the Rojo window before you press Accept.
echo Close serve.bat first.
tools\rojo.exe serve map.project.json
pause
