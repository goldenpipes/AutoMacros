# Copies the addon (AutoMacros.toc, every file it lists, the Media pictures) from this project
# into each WoW Forever client's AddOns\AutoMacros (both of Lewis's) as a plain folder, not a link: the
# CurseForge app updates AutoMacros there and, through a link, deleted project files.
# Run from the project folder:  & .\tools\sync_forever.ps1   (optionally other client folders)
param([string[]]$Client = @("C:\Program Files (x86)\World of Warcraft\_forever_", "C:\OctoWoW Forever\_forever_"))

$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot

# the files the game needs: the .toc, what it lists, the AddOn List icon
$files = @("AutoMacros.toc")
foreach ($line in Get-Content (Join-Path $project "AutoMacros.toc")) {
    $l = $line.Trim()
    if ($l -and -not $l.StartsWith("#")) { $files += $l }
}
# the pictures: the AddOn List icon and the rest of Media (the pushpin, ...)
foreach ($p in Get-ChildItem (Join-Path $project "Media") -File) {
    if ($p.Extension -in ".tga", ".blp") { $files += "Media\" + $p.Name }
}
if ($files -notcontains "Media\AutoMacros.tga") { throw "missing in the project: Media\AutoMacros.tga (nothing copied)" }
foreach ($f in $files) {
    if (-not (Test-Path (Join-Path $project $f))) { throw "missing in the project: $f (nothing copied)" }
}

foreach ($c in $Client) {
    if (-not (Test-Path $c)) { Write-Output "Skipped, no such folder: $c"; continue }
    $dest = Join-Path $c "Interface\AddOns\AutoMacros"
    if (Test-Path $dest) {
        $item = Get-Item $dest -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            # a link (junction): remove the link only, never what it points to
            [IO.Directory]::Delete($dest, $false)
        } else {
            # our own plain copy (or the CurseForge app's): replace it
            Remove-Item $dest -Recurse -Force
        }
    }

    foreach ($f in $files) {
        $to = Join-Path $dest $f
        New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
        Copy-Item (Join-Path $project $f) $to
    }
    $version = (Select-String -Path (Join-Path $dest "AutoMacros.toc") -Pattern '^## Version:\s*(.+)$').Matches[0].Groups[1].Value
    Write-Output ("Copied {0} files (AutoMacros {1}) to {2}" -f $files.Count, $version, $dest)
}
