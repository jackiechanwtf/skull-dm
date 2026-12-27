@echo off
setlocal
cd /d "%~dp0"
if not exist tools mkdir tools
if not exist tools\rojo.exe call :fetch "https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-windows-x86_64.zip" d4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82
if errorlevel 1 goto fail
if not exist tools\lune.exe call :fetch "https://github.com/lune-org/lune/releases/download/v0.10.4/lune-0.10.4-windows-x86_64.zip" 7f0161867fe1f39a7b3d4dc5854d2ddc2dfe64794a184c253953b0e4ff5f0813
if errorlevel 1 goto fail
echo Installing the Rojo plugin into Roblox Studio...
tools\rojo.exe plugin install
if errorlevel 1 goto fail
echo.
echo DONE. Restart Roblox Studio, then run build.bat
pause
exit /b 0

:fail
echo.
echo SETUP FAILED. Send a screenshot of this window.
pause
exit /b 1

:fetch
echo Downloading %~1
powershell -NoProfile -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing -Uri '%~1' -OutFile 'tools\dl.zip'; if ((Get-FileHash 'tools\dl.zip' -Algorithm SHA256).Hash -ne '%~2') { Remove-Item 'tools\dl.zip'; throw 'Checksum mismatch' }; Expand-Archive -Force 'tools\dl.zip' 'tools'; Remove-Item 'tools\dl.zip'"
exit /b %errorlevel%
