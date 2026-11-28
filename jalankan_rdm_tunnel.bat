@echo off
title RDM Tunnel - Cloudflare & Google Apps Script
cd /d "C:\rdm-tunnel"

if not exist "C:\rdm-tunnel\Start-rdm-tunnel-gas.ps1" (
    echo [ERROR] File Start-RdmTunnel-Gas.ps1 tidak ditemukan di C:\rdm-tunnel
    pause
    exit /b 1
)

echo Menjalankan RDM Tunnel (Port 1204)...
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\rdm-tunnel\Start-rdm-tunnel-gas.ps1" -Port 1204

echo.
echo Proses tunnel telah selesai atau dihentikan.
pause