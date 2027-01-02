@echo off
rem Starts the Unreal version of the street (separate from the game).
set "UE=C:\Program Files\Epic Games\UE_5.7\Engine\Binaries\Win64\UnrealEditor.exe"
if not exist "%UE%" (
  echo Could not find Unreal Engine 5.7.
  pause
  exit /b 1
)
start "" "%UE%" "%~dp0NeonStreetUE.uproject" -game -fullscreen -nosplash
