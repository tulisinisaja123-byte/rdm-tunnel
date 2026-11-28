param(
    [int]$Port = 1204,
    [string]$CloudflaredPath = "C:\rdm-tunnel\cloudflared.exe",
    [string]$GasWebAppUrl = "https://script.google.com/macros/s/AKfycbwUEO4llWwFBEikNNYUtGnqREWdrfhZJwww-sAqgKU2hbIuMEEv8KKJwuCnECCHFzwfYw/exec",
    [string]$UpdateToken = "rdm2026"
)

if (-not (Test-Path $CloudflaredPath)) {
    $cmd = Get-Command cloudflared -ErrorAction SilentlyContinue
    if ($cmd) {
        $CloudflaredPath = $cmd.Source
    } else {
        Write-Host "[ERROR] cloudflared.exe tidak ditemukan di $CloudflaredPath" -ForegroundColor Red
        exit 1
    }
}

$targetUrl = "http://localhost:$Port"
$logFile = Join-Path $env:TEMP "rdm_quick_tunnel_$Port.log"
if (Test-Path $logFile) { Remove-Item $logFile -Force }

Write-Host "Menjalankan Cloudflare Quick Tunnel ke $targetUrl ..." -ForegroundColor Cyan

$proc = Start-Process -FilePath $CloudflaredPath `
    -ArgumentList @("tunnel", "--url", $targetUrl, "--no-autoupdate") `
    -RedirectStandardError $logFile `
    -NoNewWindow `
    -PassThru

$publicUrl = $null
$timeout = 30
$elapsed = 0

while (-not $publicUrl -and $elapsed -lt $timeout -and (-not $proc.HasExited)) {
    Start-Sleep -Milliseconds 500
    $elapsed += 0.5
    if (Test-Path $logFile) {
        $content = Get-Content $logFile -Raw -ErrorAction SilentlyContinue
        if ($content -match "https://[a-zA-Z0-9-]+\.trycloudflare\.com") {
            $publicUrl = $matches[0]
        }
    }
}

if ($publicUrl) {
    Set-Clipboard -Value $publicUrl
    Write-Host ""
    Write-Host "URL TRYCLOUDFLARE AKTIF: $publicUrl" -ForegroundColor Green
    Write-Host "(Sudah disalin ke clipboard)" -ForegroundColor DarkGray

    if ($GasWebAppUrl -notlike "*GANTI_ID_DEPLOYMENT_ANDA*" -and $UpdateToken -ne "GANTI_DENGAN_TOKEN_RAHASIA_ANDA") {
        $payload = @{
            token = $UpdateToken
            url   = $publicUrl
        } | ConvertTo-Json -Compress

        try {
            $res = Invoke-RestMethod -Uri $GasWebAppUrl -Method Post -Body $payload -ContentType "application/json" -TimeoutSec 20
            if ($res.ok) {
                Write-Host "[OK] URL berhasil diperbarui ke Google Apps Script." -ForegroundColor Green
                Write-Host "Link tetap untuk dibagikan ke guru: $GasWebAppUrl" -ForegroundColor Cyan
            } else {
                Write-Host "[PERINGATAN] Apps Script menolak update: $($res.error)" -ForegroundColor Yellow
            }
        } catch {
            Write-Host "[PERINGATAN] Gagal menghubungi Google Apps Script: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    } else {
        Write-Host "[INFO] GasWebAppUrl atau UpdateToken belum diisi; lewati update otomatis." -ForegroundColor Yellow
    }
    Write-Host ""
} else {
    Write-Host "[PERINGATAN] URL trycloudflare.com belum muncul dalam $timeout detik." -ForegroundColor Yellow
}

try {
    Get-Content $logFile -Wait -Tail 15
} finally {
    if (-not $proc.HasExited) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
}