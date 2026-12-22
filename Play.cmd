@echo off
setlocal
set "engine=%~dp0Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe"
if not exist "%engine%" (
    echo Nightglass requires the supplied Godot 4.8 engine next to this launcher.
    pause
    exit /b 1
)
start "Nightglass" "%engine%" --path "%~dp0Nightglass" %*
