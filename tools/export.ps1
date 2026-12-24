# Exports the Windows and web versions and zips them for sharing.
# Usage: pwsh tools/export.ps1 [-Only Windows|Web]
param([ValidateSet('Windows', 'Web')][string]$Only)
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$builds = @(
    @{ preset = 'Windows'; folder = 'windows'; file = 'FoxIslands.exe'; zip = 'FoxIslands-windows.zip' }
    @{ preset = 'Web'; folder = 'web'; file = 'index.html'; zip = 'FoxIslands-web.zip' }
)
if ($Only) { $builds = @($builds | Where-Object { $_.preset -eq $Only }) }
# .gdignore stops Godot from importing its own output as game assets.
New-Item -ItemType Directory -Force "$project\build" | Out-Null
Set-Content "$project\build\.gdignore" ''
# One after the other, because both exports write to the same .godot cache.
foreach ($build in $builds) {
    $folder = "$project\build\$($build.folder)"
    if (Test-Path $folder) { Remove-Item $folder -Recurse -Force -Confirm:$false }
    New-Item -ItemType Directory -Force $folder | Out-Null
    $log = & $godot --headless --path $project --export-release $build.preset "build/$($build.folder)/$($build.file)" 2>&1 | Out-String -Stream
    if ($LASTEXITCODE -ne 0 -or $log -match 'ERROR') { $log -match 'ERROR|^\s+at:'; throw "$($build.preset) export failed" }
    Copy-Item "$project\LICENSES.txt" $folder
    if ($build.preset -eq 'Windows') { Copy-Item "$project\tools\windows-readme.txt" "$folder\说明.txt" }
}
$builds | ForEach-Object -Parallel {
    $zip = "$using:project\build\$($_.zip)"
    Compress-Archive -Path "$using:project\build\$($_.folder)\*" -DestinationPath $zip -Force
    '{0}  {1:N1} MB' -f $zip, ((Get-Item $zip).Length / 1MB)
}
