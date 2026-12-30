@echo off
setlocal
cd /d "%~dp0\.."
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
set "APPDATA=%TEMP%\casha-syn-%RANDOM%-%RANDOM%"
mkdir "%APPDATA%" || exit /b 1
"%GODOT%" --path . res://tests/syn_ice.tscn
if errorlevel 1 pause
