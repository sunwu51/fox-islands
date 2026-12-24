# Imports the project, then runs the playthrough, the rules test and the screenshot tour with the
# desktop and the web renderer, all at the same time.
# Usage: pwsh tests/run.ps1 [-Shots <folder>] [-Clean]
param([string]$Shots = (Join-Path $env:TEMP 'godot-demo-shots'), [switch]$Clean)

$project = Split-Path $PSScriptRoot
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$problem = 'ERROR|WARNING'
New-Item -ItemType Directory -Force $Shots, "$Shots\web" | Out-Null

# .godot only holds Godot's import cache and is rebuilt by the import below.
if ($Clean -and (Test-Path "$project\.godot")) { Remove-Item "$project\.godot" -Recurse -Force -Confirm:$false }
$import = & $godot --headless --path $project --import 2>&1 | Out-String -Stream
$failed = [bool]($import -match $problem)
"import: $($failed ? 'FAIL' : 'ok')"
$import -match "$problem|^\s+at:" | Select-Object -First 20

$runs = @(
    @{ name = 'playthrough'; expect = 'PLAYTHROUGH PASS'; args = @('--headless', '--path', $project, '--fixed-fps', '60', 'res://tests/playthrough.tscn') }
    @{ name = 'rules'; expect = 'RULES PASS'; args = @('--headless', '--path', $project, '--fixed-fps', '60', 'res://tests/rules.tscn') }
    @{ name = 'screenshots'; expect = 'SCREENSHOTS_OK'; args = @('--path', $project, 'res://tests/screenshots.tscn', '--', $Shots) }
    @{ name = 'screenshots-web'; expect = 'SCREENSHOTS_OK'; args = @('--rendering-method', 'gl_compatibility', '--path', $project, 'res://tests/screenshots.tscn', '--', "$Shots\web") }
)
$results = $runs | ForEach-Object -Parallel {
    $log = Join-Path $using:Shots "$($_.name).log"
    $process = Start-Process $using:godot -ArgumentList $_.args -NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $finished = $process.WaitForExit(50000)
    if (-not $finished) { $process.Kill($true) }
    $lines = Get-Content $log, "$log.err"
    $ok = $finished -and ($lines -match $_.expect) -and -not ($lines -match $using:problem)
    [pscustomobject]@{ Ok = $ok; Name = $_.name; Lines = ($lines -match "PLAYTHROUGH|RULES|missed|SCREENSHOTS|$using:problem|^\s+at:" | Select-Object -Unique -First 20) }
}
foreach ($result in $results) {
    "$($result.Name): $($result.Ok ? 'ok' : 'FAIL')"
    $result.Lines
    $failed = $failed -or -not $result.Ok
}
exit ($failed ? 1 : 0)
