@echo off
echo.
echo ╔════════════════════════════════════════════════╗
echo ║   🧪 Starting Payscribe Test Server...        ║
echo ╚════════════════════════════════════════════════╝
echo.

REM Check if node_modules exists
if not exist "test-server\node_modules" (
    echo 📦 Installing dependencies...
    cd test-server
    call npm install
    cd ..
    echo ✅ Dependencies installed!
    echo.
)

REM Start the server
echo 🚀 Launching server...
echo.
cd test-server
call npm start
