@echo off
setlocal
set "ER_CHECK=%~f0"
powershell.exe -NoLogo -NoProfile -Command "$src=[IO.File]::ReadAllText($env:ER_CHECK); & ([ScriptBlock]::Create(($src -split '###POWERSHELL###',3)[2]))"
if errorlevel 1 pause
exit /b %errorlevel%
###POWERSHELL###
$ErrorActionPreference='Stop'
$root=Split-Path -LiteralPath $env:ER_CHECK
$zip=Join-Path $root 'EastRoad-Godot-0.10.1-dev.zip'
$session=Join-Path ([IO.Path]::GetTempPath()) ('EastRoad-'+[guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $session
$game=Join-Path $session 'EastRoad'
$source=Join-Path $root 'EastRoad'
if(Test-Path -LiteralPath (Join-Path $root 'project.godot')){$source=$root}
if(Test-Path -LiteralPath (Join-Path $source 'assets\series\mile10\beat00.png')){
    $engine=Join-Path (Split-Path -LiteralPath $source) 'Engine\Godot.exe'
    if(Test-Path -LiteralPath (Join-Path $source 'Engine\Godot.exe')){$engine=Join-Path $source 'Engine\Godot.exe'}
    if(-not (Test-Path -LiteralPath $engine)){
        $engine=Read-Host '请输入本机 Godot 4.7.1 标准版 exe 完整路径'
        $engine=$engine.Trim().Trim('"')
        if(-not (Test-Path -LiteralPath $engine -PathType Leaf)){throw '未找到 Godot 可执行文件。'}
    }
    $null=New-Item -ItemType Directory -Path $game
    Get-ChildItem -LiteralPath $source -File | Where-Object { $_.Name -in 'project.godot','road.tscn','default_bus_layout.tres' -or $_.Extension -eq '.gd' } | Copy-Item -Destination $game
    foreach($folder in 'assets','rig','beasts','fx'){
        $from=Join-Path $source $folder
        Get-ChildItem -LiteralPath $from -Recurse -File | Where-Object {$_.Extension -notin '.uid','.import'} | ForEach-Object {
            $target=Join-Path $game ($_.FullName.Substring($source.Length+1))
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
            Copy-Item -LiteralPath $_.FullName -Destination $target
        }
    }
}elseif(Test-Path -LiteralPath $zip){
    Write-Host '正在解压 0.10.1 检查副本…'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$session)
    if(Test-Path -LiteralPath (Join-Path $session 'project.godot')){$game=$session}
    $engine=Join-Path $session 'Engine\Godot.exe'
}else{throw '请将检查文件放到 0.10.1 压缩包旁，或完整解压后双击包内的 Check-Godot.cmd。'}
$project=Join-Path $game 'project.godot'
$config=[IO.File]::ReadAllText($project) -replace '(?m)^config/name=.*$', 'config/name="EastRoad-Check-0101"'
if(-not $config.Contains('config/name="EastRoad-Check-0101"')){throw '无法隔离测试存档，已停止。'}
[IO.File]::WriteAllText($project,$config,(New-Object Text.UTF8Encoding($false)))
Write-Host "检查副本和日志保存在 $session"
function Invoke-EastRoadCheck([string]$flag,[string]$marker){
    $log=Join-Path $session "$flag.log"
    Write-Host "正在执行 $flag …"
    $proc=Start-Process -FilePath $engine -WorkingDirectory $game -ArgumentList "--headless --path . --log-file `"$log`" -- --road-test --$flag" -PassThru -WindowStyle Hidden
    if(-not $proc.WaitForExit(120000)){
        $proc.Kill()
        throw "检查超时，请查看 $log"
    }
    $body=[IO.File]::ReadAllText($log)
    if($proc.ExitCode -ne 0 -or -not $body.Contains($marker) -or $body -match '(?m)^\s*(SCRIPT ERROR|ERROR):'){
        Get-Content -LiteralPath $log -Encoding UTF8 -Tail 30
        throw "检查失败，请查看 $log"
    }
    Write-Host "$marker" -ForegroundColor Green
}
Invoke-EastRoadCheck 'verify10' 'EAST10_OK'
Invoke-EastRoadCheck 'verify99' 'MOTION99_OK'
Invoke-EastRoadCheck 'verify98' 'EAST98_OK'
Invoke-EastRoadCheck 'verify96' 'OFFLINE96_OK'
Invoke-EastRoadCheck 'verify97' 'VISUAL97_OK'
Invoke-EastRoadCheck 'verify90' 'VERIFY90_OK'
Write-Host '检查通过。试跑使用独立测试档案，下次检查可继续该档案。'
$answer=Read-Host '输入 1 试跑游戏，输入 2 打开检查副本的编辑器，直接回车退出'
if($answer -eq '1'){Start-Process -FilePath $engine -WorkingDirectory $game -ArgumentList '--path .'}
if($answer -eq '2'){Start-Process -FilePath $engine -WorkingDirectory $game -ArgumentList '--editor --path .'}
