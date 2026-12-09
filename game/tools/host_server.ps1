# 내 PC(Windows) 에서 온라인 대전 서버 + Cloudflare 터널 띄우기
#   PowerShell 에서:  .\game\tools\host_server.ps1 -Godot "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
#   고정 주소(계정·도메인, 미리 'cloudflared tunnel create gapday' 해 둔 터널):
#                     .\game\tools\host_server.ps1 -Godot ... -Tunnel gapday -PublicHost play.example.com
# 필요한 것: Godot 4.7.2 (콘솔판 exe 권장), cloudflared  →  winget install --id Cloudflare.cloudflared
# 끄기: 이 창에서 Ctrl+C (서버·터널 함께 꺼짐)
# 스크립트 실행이 막혀 있으면: PowerShell -ExecutionPolicy Bypass -File .\game\tools\host_server.ps1 -Godot ...
param(
  [string]$Godot = $env:GODOT,
  [int]$Port = 8910,
  [string]$Tunnel = "",
  [string]$PublicHost = "",
  [string]$PagesUrl = "https://sarsah93.github.io/turnsarsah-web/"
)
$ErrorActionPreference = "Stop"
$GameDir = Split-Path -Parent $PSScriptRoot
$LogDir = Join-Path (Split-Path -Parent $GameDir) "build\server-logs"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$ServerLog = Join-Path $LogDir "server.log"
$TunnelLog = Join-Path $LogDir "tunnel.log"

if (-not $Godot -or -not (Test-Path $Godot)) { Write-Host "✖ Godot 경로를 -Godot 로 지정하세요 (콘솔판 exe 권장)."; exit 1 }
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { Write-Host "✖ cloudflared 가 없어요: winget install --id Cloudflare.cloudflared"; exit 1 }

# 1) 게임 서버: 오류로 꺼지면 3초 뒤 자동으로 다시 켬 (백그라운드 작업)
$server = Start-Job -ArgumentList $Godot, $GameDir, $Port, $ServerLog -ScriptBlock {
  param($g, $dir, $port, $log)
  while ($true) {
    Add-Content $log "[$(Get-Date -Format s)] server start"
    & $g --headless --path $dir res://scenes/server.tscn -- --port=$port *>> $log
    Add-Content $log "[$(Get-Date -Format s)] server exited ($LASTEXITCODE) -> restart in 3s"
    Start-Sleep 3
  }
}
for ($i = 0; $i -lt 30; $i++) {
  if ((Test-Path $ServerLog) -and (Select-String -Path $ServerLog -Pattern "listening on $Port" -Quiet)) { break }
  Start-Sleep 1
}
Write-Host "✔ 게임 서버: ws://127.0.0.1:$Port  (기록: $ServerLog)"

# 2) 터널: 공유기 포트를 열지 않고, 이 PC 에서 Cloudflare 로 나가는 연결만 만든다(내 IP 는 드러나지 않음).
if (Test-Path $TunnelLog) { Remove-Item $TunnelLog }
if ($Tunnel) {
  if (-not $PublicHost) { Write-Host "✖ -PublicHost 고정 주소(예: play.example.com)를 함께 지정하세요."; Stop-Job $server; exit 1 }
  $cf = Start-Process cloudflared -ArgumentList "tunnel","--no-autoupdate","run","--url","http://localhost:$Port",$Tunnel -RedirectStandardError $TunnelLog -NoNewWindow -PassThru
  $HostName = $PublicHost
} else {
  $cf = Start-Process cloudflared -ArgumentList "tunnel","--no-autoupdate","--url","http://localhost:$Port" -RedirectStandardError $TunnelLog -NoNewWindow -PassThru
  $HostName = ""
  for ($i = 0; $i -lt 40 -and -not $HostName; $i++) {
    Start-Sleep 1
    if (Test-Path $TunnelLog) {
      $m = Select-String -Path $TunnelLog -Pattern "[a-z0-9-]+\.trycloudflare\.com" | Select-Object -First 1
      if ($m) { $HostName = $m.Matches[0].Value }
    }
  }
  if (-not $HostName) { Write-Host "✖ 터널 주소를 받지 못했어요. $TunnelLog 확인"; Stop-Process $cf -ErrorAction SilentlyContinue; Stop-Job $server; exit 1 }
}

Write-Host "✔ 터널: wss://$HostName"
Write-Host ""
Write-Host "▶ 친구에게 보낼 링크 (이 주소로 열면 이 서버로 붙어요):"
Write-Host "   $($PagesUrl)?server=wss://$HostName"
Write-Host ""
Write-Host "  (Ctrl+C 로 끄기. 임시 주소는 켤 때마다 바뀌어요.)"
try {
  while ($true) { Start-Sleep 5; if ($cf.HasExited) { Write-Host "✖ 터널이 꺼졌어요. $TunnelLog 확인"; break } }
} finally {
  Write-Host "■ 끄는 중…"
  Stop-Process $cf -ErrorAction SilentlyContinue
  Stop-Job $server; Remove-Job $server -Force
  Get-Process | Where-Object { $_.Path -eq $Godot } | Stop-Process -ErrorAction SilentlyContinue
}
