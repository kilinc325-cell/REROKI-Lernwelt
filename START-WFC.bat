@echo off
cd /d "%~dp0"
for %%G in (Godot*.exe) do (
    start "" "%%~fG" --path "%~dp0"
    exit /b
)
echo Godot-Programmdatei fehlt.
echo Bitte Godot 4 Standard fuer Windows herunterladen,
echo auspacken und die Godot-EXE in diesen Ordner legen.
echo https://godotengine.org/download/windows/
pause
