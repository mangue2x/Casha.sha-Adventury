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
echo == Abertura do jogo
"%GODOT%" --headless --path . -- --ate-o-titulo || exit /b 1
echo == Trocas de tela
REM O roteiro cria campanhas: usa uma pasta de saves separada.
setlocal
set "APPDATA=%TEMP%\casha-check"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"%GODOT%" --headless --path . res://tests/transicoes.tscn -- --papel=abertura || exit /b 1
"%GODOT%" --headless --path . res://tests/transicoes.tscn -- --papel=solo || exit /b 1
"%GODOT%" --headless --path . res://tests/transicoes.tscn -- --papel=viagem || exit /b 1
"%GODOT%" --headless --path . res://tests/segundo_plano.tscn -- --papel=fundo --toque || exit /b 1
"%GODOT%" --headless --path . res://tests/segundo_plano.tscn -- --papel=fundo_luta --toque || exit /b 1
"%GODOT%" --headless --path . res://tests/musica.tscn -- --papel=musica || exit /b 1
"%GODOT%" --headless --path . res://tests/ceu.tscn -- --papel=ceu || exit /b 1
"%GODOT%" --headless --path . res://tests/banda.tscn -- --papel=banda || exit /b 1
echo == Abertura da aventura
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=ajuda || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=pular || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=resgate || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=retomar || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=atalho || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=briga || exit /b 1
"%GODOT%" --headless --max-fps 60 --path . res://tests/prologo.tscn -- --papel=briga --toque || exit /b 1
echo == Estabilidade
"%GODOT%" --headless --path . res://tests/estabilidade.tscn || exit /b 1
echo == TUDO OK
