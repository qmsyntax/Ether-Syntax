@echo off
rem Starts the neon street test (separate from the game; the game's saves are not touched).
setlocal
set "GODOT="
for /f "delims=" %%F in ('dir /b /s "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot_v*_win64.exe" 2^>nul') do set "GODOT=%%F"
if not defined GODOT (
  echo Could not find Godot. Is it installed?
  pause
  exit /b 1
)
set "HERE=%~dp0"
start "" "%GODOT%" --path "%HERE:~0,-1%" --fullscreen
endlocal
