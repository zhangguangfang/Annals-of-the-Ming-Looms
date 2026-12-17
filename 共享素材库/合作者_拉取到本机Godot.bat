@echo off
chcp 65001 >nul
set "SRC=%~dp0Godot_Assets"
set "DST=%USERPROFILE%\Documents\Godot\Fuyue_Shared_Assets"

echo ========================================================
echo   《负岳》Godot 素材库 -> 同步到本机非云盘目录
echo ========================================================
echo 源目录（OneDrive）：%SRC%
echo 目标目录（本机）：  %DST%
echo.
echo 说明：将素材同步到本机目录再用 Godot 打开，可避免 .godot 缓存上传云盘造成冲突。
echo.

if not exist "%DST%" mkdir "%DST%"
robocopy "%SRC%" "%DST%" /MIR /XD ".godot" ".git" /XF "*.tmp" "*.bak" "Thumbs.db" /R:2 /W:2 /NP /NDL

echo.
if %ERRORLEVEL% LSS 8 (
    echo [成功] 已同步最新《负岳》Godot 素材到：%DST%
    echo        请用 Godot 4.7.2 导入该目录下的 project.godot（或拷入主工程）。
) else (
    echo [警告] 同步返回错误码 %ERRORLEVEL%，请检查 OneDrive 文件是否已下载到本地。
)
echo.
pause
