[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host " go-watchdog Linux 바이너리 크로스 빌드 시작" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

$env:GOOS="linux"
$env:GOARCH="amd64"

Write-Host "[1/2] 수집 서버(server) 빌드 중..." -ForegroundColor Yellow
go build -o bin/server ./server
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ [ERROR] 서버 빌드 실패!" -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host "[2/2] 자원 수집 에이전트(agent) 빌드 중..." -ForegroundColor Yellow
go build -o bin/agent ./agent
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ [ERROR] 에이전트 빌드 실패!" -ForegroundColor Red
    exit $LASTEXITCODE
}

$env:GOOS=""
$env:GOARCH=""

Write-Host "=========================================" -ForegroundColor Green
Write-Host " 🎉 Linux 빌드가 성공적으로 완료되었습니다!" -ForegroundColor Green
Write-Host " 📁 산출물 위치: bin/server, bin/agent" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
