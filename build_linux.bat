@echo off
chcp 65001 > nul
echo =========================================
echo  go-watchdog Linux 바이너리 크로스 빌드 시작
echo =========================================

set GOOS=linux
set GOARCH=amd64

echo [1/2] 수집 서버(server) 빌드 중...
go build -o bin/server ./server
if %ERRORLEVEL% neq 0 (
    echo ❌ [ERROR] 서버 빌드에 실패했습니다.
    pause
    exit /b %ERRORLEVEL%
)

echo [2/2] 자원 수집 에이전트(agent) 빌드 중...
go build -o bin/agent ./agent
if %ERRORLEVEL% neq 0 (
    echo ❌ [ERROR] 에이전트 빌드에 실패했습니다.
    pause
    exit /b %ERRORLEVEL%
)

set GOOS=
set GOARCH=

echo =========================================
echo  🎉 Linux 빌드가 성공적으로 완료되었습니다!
echo  📁 산출물 위치: bin/server, bin/agent
echo =========================================
pause
