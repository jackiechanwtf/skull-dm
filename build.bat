@echo off
cd /d "%~dp0"
if not exist tools\lune.exe (
  echo Run setup.bat first.
  pause
  exit /b 1
)
tools\lune.exe run scripts/build.luau
echo.
echo Open build\SkullDM.rbxl in Roblox Studio.
pause
