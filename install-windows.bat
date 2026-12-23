@echo off
setlocal
set "TARGET=%USERPROFILE%\Desktop\TaubenSimulator.rbxlx"
set "URL=https://github.com/weiseanakin-lab/owner-repo/raw/refs/heads/vibe/roblox-tauben-simulator-410247/TaubenSimulator.rbxlx"
echo Lade Tauben Simulator fuer Roblox Studio herunter ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri '%URL%' -OutFile '%TARGET%'"
if errorlevel 1 (
  echo Download fehlgeschlagen. Bitte Internetverbindung pruefen.
  pause
  exit /b 1
)
echo.
echo Fertige Datei: %TARGET%
start "" "%TARGET%"
echo Falls Roblox Studio nicht automatisch startet: File ^> Open from File ^> Desktop ^> TaubenSimulator.rbxlx
pause
