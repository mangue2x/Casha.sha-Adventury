@echo off
REM Abre o jogo desta pasta com saves separados: nada mexe nos saves de verdade.
REM Uso: set GODOT=C:\Godot\Godot_v4.8-stable_win64.exe  e depois  tools\testar.bat
REM Com os controles do celular: tools\testar.bat --toque
if "%GODOT%"=="" set GODOT=godot
cd /d "%~dp0\.."
set "APPDATA=%TEMP%\casha-teste"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"%GODOT%" --headless --path . --import >NUL 2>&1
"%GODOT%" --path . -- %*
