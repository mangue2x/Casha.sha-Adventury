@echo off
REM Verificacao completa do projeto (Windows).
REM Uso: set GODOT=C:\Godot\Godot_v4.8-stable_win64_console.exe  e depois  tools\check.bat
if "%GODOT%"=="" set GODOT=godot
cd /d "%~dp0\.."
echo == Importando projeto
"%GODOT%" --headless --path . --import >NUL 2>&1
echo == Testes unitarios
"%GODOT%" --headless --path . res://tests/test_runner.tscn || exit /b 1
echo == Teste de fumaca da cena de integracao
"%GODOT%" --headless --path . -- --smoke || exit /b 1
echo == TUDO OK
