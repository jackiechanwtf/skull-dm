@echo off
setlocal
cd /d "%~dp0"
set VER=7.7.1
set ZIP=rojo-%VER%-windows-x86_64.zip
if not exist tools mkdir tools
if exist tools\rojo.exe goto plugin
echo Downloading Rojo %VER% from the official GitHub release...
powershell -NoProfile -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/rojo-rbx/rojo/releases/download/v%VER%/%ZIP%' -OutFile 'tools\%ZIP%'; if ((Get-FileHash 'tools\%ZIP%' -Algorithm SHA256).Hash -ne 'd4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82') { Remove-Item 'tools\%ZIP%'; throw 'Checksum mismatch' }; Expand-Archive -Force 'tools\%ZIP%' 'tools'; Remove-Item 'tools\%ZIP%'"
if errorlevel 1 goto fail
:plugin
echo Installing the Rojo plugin into Roblox Studio...
tools\rojo.exe plugin install
if errorlevel 1 goto fail
echo.
echo DONE. Restart Roblox Studio, then run serve.bat
pause
exit /b 0
:fail
echo.
echo SETUP FAILED. Send a screenshot of this window.
pause
exit /b 1
