<#
.SYNOPSIS
  Copies addons from this repo into the WoW Forever AddOns folder, and optionally zips them.

.EXAMPLE
  .\scripts\deploy.ps1                 # every addon in the repo
  .\scripts\deploy.ps1 LFGRivals       # just one
  .\scripts\deploy.ps1 LFGRivals BisTracker   # several
  .\scripts\deploy.ps1 LFGRivals -Zip  # also write dist\LFGRivals.zip

.NOTES
  An addon is any top-level folder with a <Folder>.toc inside it.
  The installed folder is made to match the repo exactly: changed files are
  overwritten and files no longer in the repo are removed. Only that addon's
  own folder is touched; saved settings live in WTF\ and are never affected.
  New files (e.g. a .tga icon) need a full game restart, not just /reload.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
  # Addon names, comma- or space-separated: deploy.ps1 LFGRivals BisTracker
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Addon,
  [string]$AddOnsPath = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns",
  [switch]$Zip
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

$all = Get-ChildItem $root -Directory | Where-Object { Test-Path (Join-Path $_.FullName "$($_.Name).toc") }
if ($Addon) {
  $all = foreach ($name in $Addon) {
    $d = $all | Where-Object Name -eq $name
    if (-not $d) { throw "No addon folder '$name' (with $name.toc) in $root" }
    $d
  }
}
if (-not (Test-Path $AddOnsPath)) { throw "AddOns folder not found: $AddOnsPath (pass -AddOnsPath)" }
# Absolute path: the stale-file cleanup below compares full paths, and a relative one would match nothing.
$AddOnsPath = (Resolve-Path $AddOnsPath).ProviderPath

$shared = Get-ChildItem (Join-Path $root "shared") -Filter *.lua

foreach ($a in $all) {
  # Addons carry copies of the files in shared\; the ones in shared\ are the ones to edit.
  foreach ($s in $shared) {
    $copy = Join-Path $a.FullName $s.Name
    if ((Test-Path $copy) -and (Get-FileHash $copy).Hash -ne (Get-FileHash $s.FullName).Hash) {
      Copy-Item $s.FullName $copy -Force
      Write-Host "$($a.Name): $($s.Name) updated from shared\$($s.Name) (commit it)"
    }
  }

  $dst = Join-Path $AddOnsPath $a.Name
  New-Item -ItemType Directory -Force $dst | Out-Null

  $files = Get-ChildItem $a.FullName -Recurse -File
  foreach ($f in $files) {
    $rel = $f.FullName.Substring($a.FullName.Length + 1)
    $to = Join-Path $dst $rel
    New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
    Copy-Item $f.FullName $to -Force
  }
  # Remove files that were deleted from the repo.
  $keep = @{}
  foreach ($f in $files) { $keep[$f.FullName.Substring($a.FullName.Length + 1).ToLower()] = $true }
  foreach ($f in Get-ChildItem $dst -Recurse -File) {
    $rel = $f.FullName.Substring($dst.Length + 1).ToLower()
    if (-not $keep[$rel]) { Remove-Item $f.FullName -Force; Write-Host "  removed $rel" }
  }

  $ver = (Select-String -Path (Join-Path $a.FullName "$($a.Name).toc") -Pattern '^## Version:\s*(.+)$').Matches.Groups[1].Value
  Write-Host "$($a.Name) $ver -> $dst ($($files.Count) files)"

  if ($Zip) {
    $dist = Join-Path $root "dist"
    New-Item -ItemType Directory -Force $dist | Out-Null
    $zipPath = Join-Path $dist "$($a.Name).zip"
    Compress-Archive -Path $a.FullName -DestinationPath $zipPath -Force
    Write-Host "  zipped -> $zipPath"
  }
}
