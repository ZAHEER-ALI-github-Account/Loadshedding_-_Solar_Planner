@echo off
setlocal EnableExtensions
title PowerPlan - Smart Load-Shedding and Solar Planner

rem ============================================================
rem  PowerPlan launcher for Windows. Just double-click this file.
rem  1. checks Python 3.10+   2. makes .venv (first time only)
rem  3. installs requirements (first time only)   4. starts the app
rem ============================================================

rem Always work inside the folder this file is in (spaces and & are fine).
cd /d "%~dp0"

echo.
echo  ==========================================================
echo     PowerPlan - Smart Load-Shedding and Solar Planner
echo  ==========================================================
echo.

rem ---------- Step 1: find Python 3.10 or newer ----------
echo  [1/4] Checking Python...
set "PY="
py -3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if not errorlevel 1 set "PY=py -3"
if defined PY goto :python_ok
python -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if not errorlevel 1 set "PY=python"
if defined PY goto :python_ok
python3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if not errorlevel 1 set "PY=python3"
if defined PY goto :python_ok

echo.
echo  ----------------------------------------------------------
echo   Python 3.10 or newer was NOT found on this computer.
echo.
echo   1. Download Python from:  https://www.python.org/downloads/
echo   2. Run the installer and TICK the box
echo        "Add Python to PATH"   (at the bottom of the first screen)
echo   3. Finish the install, then double-click run.bat again.
echo  ----------------------------------------------------------
goto :fail

:python_ok
for /f "delims=" %%v in ('%PY% -c "import platform; print(platform.python_version())"') do set "PYVER=%%v"
echo        Found Python %PYVER%

rem ---------- Step 2: virtual environment ----------
echo  [2/4] Preparing the private Python folder (.venv)...
if exist ".venv\Scripts\python.exe" (
    ".venv\Scripts\python.exe" -c "import sys" >nul 2>&1
    if errorlevel 1 (
        echo        The old .venv folder is broken - making a new one...
        rmdir /s /q ".venv"
    )
)
if not exist ".venv\Scripts\python.exe" (
    echo        Creating .venv - this takes a few seconds the first time...
    %PY% -m venv .venv
    if errorlevel 1 (
        echo.
        echo   Could not create the .venv folder.
        echo   Try moving the project to a simple folder such as your Desktop or Documents.
        goto :fail
    )
    if exist ".venv\installed.ok" del ".venv\installed.ok"
) else (
    echo        .venv already exists.
)

rem ---------- Step 3: install Flask (first time only) ----------
echo  [3/4] Checking the required packages...
if exist ".venv\installed.ok" (
    echo        Already installed.
) else (
    echo        Installing Flask from requirements.txt - needs internet, about 1 minute...
    ".venv\Scripts\python.exe" -m pip install --disable-pip-version-check -r requirements.txt
    if errorlevel 1 (
        echo.
        echo   Installing the packages FAILED.
        echo   Check your internet connection, then double-click run.bat again.
        goto :fail
    )
    echo ok> ".venv\installed.ok"
    echo        Packages installed.
)

rem ---------- Step 4: start the app ----------
echo  [4/4] Starting PowerPlan - your browser will open by itself...
set "POWERPLAN_LAUNCHER=1"
".venv\Scripts\python.exe" app.py
if errorlevel 1 (
    echo.
    echo   PowerPlan stopped because of an error - see the messages above.
    goto :fail
)
echo.
echo  PowerPlan has stopped.
endlocal
exit /b 0

:fail
echo.
echo  Press any key to close this window...
pause >nul
endlocal
exit /b 1
