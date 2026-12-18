$ErrorActionPreference = "Stop"
$godot = "C:\Users\ZhuanZ\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$projectDir = "D:\MingZhizao_Hackathon\game_project"
$outDir = "D:\MingZhizao_Hackathon\exports\windows"
$outExe = "$outDir\MingZhizao.exe"

if (-not (Test-Path $godot)) {
    throw "未找到 Godot 控制台可执行文件: $godot"
}

New-Item -ItemType Directory -Path $outDir -Force | Out-Null

Write-Host "[1/2] 正在刷新 Godot 资源导入..." -ForegroundColor Cyan
& $godot --headless --path $projectDir --import
if ($LASTEXITCODE -ne 0) {
    Write-Warning "导入阶段返回码 $LASTEXITCODE，继续尝试导出..."
}

Write-Host "[2/2] 正在导出 Windows Release 可执行包 -> $outExe" -ForegroundColor Cyan
& $godot --headless --path $projectDir --export-release "Windows Desktop" $outExe
if ($LASTEXITCODE -ne 0) {
    throw "Godot 导出失败，退出码：$LASTEXITCODE"
}

if (Test-Path $outExe) {
    $sizeMB = [math]::Round((Get-Item $outExe).Length / 1MB, 2)
    Write-Host "导出成功！文件：$outExe ($sizeMB MB)" -ForegroundColor Green
} else {
    throw "未在目标路径检测到导出的 EXE：$outExe"
}
