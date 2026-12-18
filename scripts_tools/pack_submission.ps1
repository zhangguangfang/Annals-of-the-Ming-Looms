$ErrorActionPreference = "Stop"
$root = "D:\MingZhizao_Hackathon"
$packDir = "$root\exports\usb_submission_pack"

Write-Host "正在组装 U 盘双保险交付包 -> $packDir" -ForegroundColor Cyan
if (Test-Path $packDir) { Remove-Item -Recurse -Force $packDir }
New-Item -ItemType Directory -Path "$packDir\01_Game_Windows" -Force | Out-Null
New-Item -ItemType Directory -Path "$packDir\02_Demo_Video" -Force | Out-Null
New-Item -ItemType Directory -Path "$packDir\03_Hackathon_Records" -Force | Out-Null
New-Item -ItemType Directory -Path "$packDir\04_AI_And_Fix_Evidence" -Force | Out-Null

if (Test-Path "$root\exports\windows\*") {
    Copy-Item -Path "$root\exports\windows\*" -Destination "$packDir\01_Game_Windows" -Recurse -Force
}
if (Test-Path "$root\recordings\final_demo\*") {
    Copy-Item -Path "$root\recordings\final_demo\*" -Destination "$packDir\02_Demo_Video" -Recurse -Force
}
Copy-Item -Path "$root\hackathon_records\*" -Destination "$packDir\03_Hackathon_Records" -Recurse -Force
if (Test-Path "$root\assets_raw\manual_fixes_comparison\*") {
    Copy-Item -Path "$root\assets_raw\manual_fixes_comparison\*" -Destination "$packDir\04_AI_And_Fix_Evidence" -Recurse -Force
}
Copy-Item -LiteralPath "$root\game_project\assets\fonts\OFL_LICENSE.txt" -Destination "$packDir\03_Hackathon_Records\Font_OFL_LICENSE.txt" -Force

Write-Host "打包完成！请将整个目录复制到 U 盘并现场验证可运行：" -ForegroundColor Green
Write-Host "  $packDir" -ForegroundColor Yellow
Get-ChildItem -Path $packDir -Recurse | Select-Object FullName, Length | Format-Table -AutoSize
