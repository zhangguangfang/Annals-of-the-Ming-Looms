param(
    [string]$Note = "定时工程快照"
)

$ErrorActionPreference = "Stop"
$root = "D:\MingZhizao_Hackathon"
$ts = Get-Date -Format "yyyyMMdd_HHmm"
$humanTs = Get-Date -Format "yyyy-MM-dd HH:mm"
$zipName = "MingZhizao_snapshot_$ts.zip"
$zipPath = Join-Path "$root\snapshots" $zipName
$tempStage = Join-Path $env:TEMP "mingzhizao_snap_$ts"

Write-Host "[1/4] 正在整理快照内容（自动排除 .godot 缓存）..." -ForegroundColor Cyan
if (Test-Path $tempStage) { Remove-Item -Recurse -Force $tempStage }
New-Item -ItemType Directory -Path "$tempStage\game_project" -Force | Out-Null
New-Item -ItemType Directory -Path "$tempStage\hackathon_records" -Force | Out-Null

# Copy game_project excluding .godot cache
Get-ChildItem -LiteralPath "$root\game_project" -Force | Where-Object { $_.Name -ne ".godot" } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination "$tempStage\game_project" -Recurse -Force
}
Copy-Item -LiteralPath "$root\hackathon_records\*" -Destination "$tempStage\hackathon_records" -Recurse -Force

Write-Host "[2/4] 正在压缩生成快照: $zipPath" -ForegroundColor Cyan
Compress-Archive -Path "$tempStage\*" -DestinationPath $zipPath -Force
Remove-Item -Recurse -Force $tempStage

Write-Host "[3/4] 正在记录到 01_工程进度与版本快照日志.md..." -ForegroundColor Cyan
$logFile = "$root\hackathon_records\01_工程进度与版本快照日志.md"
$logLine = "| $humanTs | snapshot-$ts | $Note | ``snapshots/$zipName`` | 待同步 U 盘 | 团队 |"
Add-Content -LiteralPath $logFile -Value $logLine -Encoding UTF8

Write-Host "[4/4] 正在创建本地 Git 提交与时间戳 Tag（如有改动）..." -ForegroundColor Cyan
Push-Location $root
try {
    $status = git status --porcelain
    if ($status) {
        git add -A
        git commit -m "snapshot($ts): $Note" | Out-Null
    }
    git tag -f "snap-$ts" | Out-Null
} finally {
    Pop-Location
}

$sizeMB = [math]::Round((Get-Item $zipPath).Length / 1MB, 2)
Write-Host "快照完成：$zipPath ($sizeMB MB)" -ForegroundColor Green
