@echo off
REM AI Content Creator - Master Startup Script for Windows
REM This script automatically handles dependency installation and runs the application

setlocal enabledelayedexpansion

echo [INFO] Starting AI Content Creator setup...

REM Get the directory where the script is located
set "SCRIPT_DIR=%~dp0"
cd /d "%SCRIPT_DIR%"

REM Check for Python
echo [INFO] Checking Python installation...
python --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Python is not installed. Please install Python 3.8 or higher.
    pause
    exit /b 1
)
for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYTHON_VERSION=%%i
echo [SUCCESS] Found Python %PYTHON_VERSION%

REM Check for Node.js
echo [INFO] Checking Node.js installation...
node --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js is not installed. Please install Node.js 14 or higher.
    pause
    exit /b 1
)
for /f "tokens=*" %%i in ('node --version') do set NODE_VERSION=%%i
echo [SUCCESS] Found Node.js %NODE_VERSION%

REM Check for npm
npm --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] npm is not installed. Please install npm.
    pause
    exit /b 1
)

REM Setup Backend
echo [INFO] Setting up Backend...
cd /d "%SCRIPT_DIR%\backend"

REM Create virtual environment if it doesn't exist
if not exist "venv" (
    echo [INFO] Creating Python virtual environment...
    python -m venv venv
    echo [SUCCESS] Virtual environment created
) else (
    echo [SUCCESS] Virtual environment already exists
)

REM Activate virtual environment
echo [INFO] Activating virtual environment...
call venv\Scripts\activate.bat

REM Check if dependencies need to be installed
set INSTALL_BACKEND_DEPS=0

if not exist "venv\.dependencies_installed" (
    set INSTALL_BACKEND_DEPS=1
) else (
    REM Check if requirements.txt is newer than the marker file
    for %%A in (requirements.txt) do set REQ_DATE=%%~tA
    for %%A in (venv\.dependencies_installed) do set MARKER_DATE=%%~tA
    if "!REQ_DATE!" gtr "!MARKER_DATE!" (
        echo [WARNING] requirements.txt has been modified since last install
        set INSTALL_BACKEND_DEPS=1
    )
)

if !INSTALL_BACKEND_DEPS! equ 1 (
    echo [INFO] Installing Python dependencies...
    python -m pip install --upgrade pip
    pip install -r requirements.txt
    type nul > venv\.dependencies_installed
    echo [SUCCESS] Python dependencies installed
) else (
    echo [SUCCESS] Python dependencies already installed and up to date
)

REM Check for .env file
if not exist ".env" (
    echo [WARNING] .env file not found in backend directory
    echo [WARNING] Please create a .env file with your GOOGLE_AI_API_KEY
)

REM Setup Frontend
echo [INFO] Setting up Frontend...
cd /d "%SCRIPT_DIR%\frontend"

REM Check if node_modules exists
set INSTALL_FRONTEND_DEPS=0

if not exist "node_modules" (
    set INSTALL_FRONTEND_DEPS=1
) else (
    if not exist "node_modules\.last_install" (
        set INSTALL_FRONTEND_DEPS=1
    ) else (
        REM Check if package.json is newer than the marker file
        for %%A in (package.json) do set PKG_DATE=%%~tA
        for %%A in (node_modules\.last_install) do set MARKER_DATE=%%~tA
        if "!PKG_DATE!" gtr "!MARKER_DATE!" (
            echo [WARNING] package.json has been modified since last install
            set INSTALL_FRONTEND_DEPS=1
        )
    )
)

if !INSTALL_FRONTEND_DEPS! equ 1 (
    echo [INFO] Installing Node.js dependencies...
    call npm install
    type nul > node_modules\.last_install
    echo [SUCCESS] Node.js dependencies installed
) else (
    echo [SUCCESS] Node.js dependencies already installed and up to date
)

REM Start the application
cd /d "%SCRIPT_DIR%"
echo [SUCCESS] Setup complete!
echo.
echo [INFO] Starting AI Content Creator...
echo.

REM Create logs directory
if not exist "logs" mkdir logs

REM Start Backend
echo [INFO] Starting Flask backend on http://localhost:5001
cd /d "%SCRIPT_DIR%\backend"
start "AI Content Creator - Backend" /min cmd /c "call venv\Scripts\activate.bat && set FLASK_RUN_PORT=5001 && python run.py > ..\logs\backend.log 2>&1"
echo [SUCCESS] Backend started

REM Wait a moment for backend to start
timeout /t 3 /nobreak >nul

REM Start Frontend
echo [INFO] Starting Next.js frontend on http://localhost:3000
cd /d "%SCRIPT_DIR%\frontend"
start "AI Content Creator - Frontend" cmd /c "npm run dev > ..\logs\frontend.log 2>&1"
echo [SUCCESS] Frontend started

echo.
echo ===================================
echo AI Content Creator is now running!
echo ===================================
echo.
echo [INFO] Frontend: http://localhost:3000
echo [INFO] Backend:  http://localhost:5001
echo.
echo [INFO] Logs are being written to:
echo [INFO]   - Backend:  logs\backend.log
echo [INFO]   - Frontend: logs\frontend.log
echo.
echo [INFO] Two new windows have been opened for backend and frontend
echo [INFO] Close those windows to stop the services
echo.
pause
