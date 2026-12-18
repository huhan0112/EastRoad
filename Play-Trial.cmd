@echo off
setlocal
cd /d "%~dp0"
if exist "Engine\Godot.exe" (
    start "" "Engine\Godot.exe" --path . -- --east-trial
    exit /b
)
if exist "..\Engine\Godot.exe" (
    start "" "..\Engine\Godot.exe" --path . -- --east-trial
    exit /b
)
echo Please put Godot 4.7.1 in Engine\Godot.exe
pause
