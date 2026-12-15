@echo off
echo ===================================================
echo [Go-Watchdog] Deploying watchdog-checker to Ubuntu...
echo ===================================================

if not exist bin\watchdog-checker (
    echo [ERROR] watchdog-checker binary not found in bin directory!
    echo Please run build.bat first to compile the checker.
    pause
    exit /b 1
)

set KEY_PATH="h:\ssh-key-2026-06-19.key"
set SERVER_IP=140.245.64.172
set SERVER_USER=ubuntu
set TARGET_DIR=/home/ubuntu/watchdog-checker

echo 1. Preparing remote directory and stopping existing watchdog-checker...
ssh -n -i %KEY_PATH% %SERVER_USER%@%SERVER_IP% "mkdir -p %TARGET_DIR% && (sudo systemctl stop watchdog-checker 2>/dev/null || true) && (pkill -x watchdog-checker 2>/dev/null || true)"
if %ERRORLEVEL% neq 0 (
    echo [ERROR] SSH connection failed!
    pause
    exit /b 1
)

echo 2. Uploading watchdog-checker binary via SCP...
scp -i %KEY_PATH% bin\watchdog-checker %SERVER_USER%@%SERVER_IP%:%TARGET_DIR%/watchdog-checker
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Binary SCP transfer failed!
    pause
    exit /b 1
)

echo 3. Uploading config.json only if it does not already exist on server...
ssh -n -i %KEY_PATH% %SERVER_USER%@%SERVER_IP% "test -f %TARGET_DIR%/config.json"
if %ERRORLEVEL% equ 0 (
    echo    Existing remote config.json preserved.
    goto upload_service
)
echo    No remote config.json found. Uploading checker\config.json...
scp -i %KEY_PATH% checker\config.json %SERVER_USER%@%SERVER_IP%:%TARGET_DIR%/config.json
if %ERRORLEVEL% neq 0 (
    echo [ERROR] config.json SCP transfer failed!
    pause
    exit /b 1
)

:upload_service
echo 4. Uploading systemd unit file...
scp -i %KEY_PATH% checker\watchdog-checker.service %SERVER_USER%@%SERVER_IP%:%TARGET_DIR%/watchdog-checker.service
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Service unit SCP transfer failed!
    pause
    exit /b 1
)

echo 5. Installing systemd service and starting watchdog-checker...
ssh -n -i %KEY_PATH% %SERVER_USER%@%SERVER_IP% "chmod +x %TARGET_DIR%/watchdog-checker && chmod 600 %TARGET_DIR%/config.json && sed -i 's/\r$//' %TARGET_DIR%/watchdog-checker.service && sudo mv %TARGET_DIR%/watchdog-checker.service /etc/systemd/system/watchdog-checker.service && sudo systemctl daemon-reload && sudo systemctl enable watchdog-checker && sudo systemctl restart watchdog-checker && sudo systemctl status watchdog-checker --no-pager"
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Failed to register or start systemd service!
    pause
    exit /b 1
)

echo ===================================================
echo [SUCCESS] watchdog-checker deployed and running!
echo Logs: ssh -i %KEY_PATH% %SERVER_USER%@%SERVER_IP% "sudo journalctl -u watchdog-checker -f"
echo ===================================================
pause
