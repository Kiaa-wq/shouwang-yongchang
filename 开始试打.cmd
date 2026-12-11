@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
set "engine="
for %%F in ("Dora.exe" "Dora SSR\Dora.exe" "..\Dora.exe" "..\Dora SSR\Dora.exe") do if not defined engine if exist "%%~fF" set "engine=%%~fF"
if not defined engine if defined DORA_EXE if exist "%DORA_EXE%" set "engine=%DORA_EXE%"
for %%F in ("%LOCALAPPDATA%\Programs\Dora SSR\Dora.exe" "%ProgramFiles%\Dora SSR\Dora.exe") do if not defined engine if exist "%%~fF" set "engine=%%~fF"
if not defined engine for %%F in (Dora.exe) do set "engine=%%~$PATH:F"
if not defined engine (
  echo 找不到 Dora 引擎。请将 Dora 运行包放在本脚本旁的「Dora SSR」文件夹，或设置 DORA_EXE 指向 Dora.exe。
  pause
  popd
  exit /b 1
)
start "" "%engine%" --asset "%CD%"
set "launchStatus=%errorlevel%"
popd
exit /b %launchStatus%
