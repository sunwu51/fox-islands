# Exports the web version and publishes it to GitHub Pages (the gh-pages branch).
# Usage: pwsh tools/deploy.ps1 [-Trailer <extra lines for the commit message>]
param([string]$Trailer)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$project = Split-Path $PSScriptRoot
$remote = git -C $project remote get-url origin
& "$PSScriptRoot\export.ps1" -Only Web

# gh-pages only ever holds the newest build, so it is rebuilt as a single commit
# instead of adding another 30 MB to the history on every release.
$site = Join-Path ([IO.Path]::GetTempPath()) "fox-islands-pages-$PID"
Copy-Item "$project\build\web" $site -Recurse
try {
    New-Item "$site\.nojekyll" -ItemType File | Out-Null
    git -C $site init --quiet --initial-branch gh-pages
    git -C $site config core.autocrlf false
    git -C $site config user.name (git -C $project config user.name)
    git -C $site config user.email (git -C $project config user.email)
    git -C $site add --all
    $message = "Publish web build of $(git -C $project rev-parse --short HEAD)"
    if ($Trailer) { $message += "`n`n$Trailer" }
    git -C $site commit --quiet -m $message
    git -C $site push --quiet --force $remote gh-pages
    'Published. GitHub needs a minute or so to update the page.'
} finally {
    Remove-Item $site -Recurse -Force -Confirm:$false
}
