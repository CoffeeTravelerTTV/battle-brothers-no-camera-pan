# build.ps1 — package mod_no_camera_pan into a game-ready zip.
#
# Produces mod_no_camera_pan.zip with the `scripts/` tree at the archive ROOT and
# FORWARD-SLASH entry paths (the Battle Brothers loader matches vanilla paths like
# "scripts/ui/...", so backslash separators — which Compress-Archive can emit on
# Windows PowerShell 5.1 — would silently fail to override). We build the archive
# by hand with System.IO.Compression to guarantee correct entry names.
#
# Usage:  powershell -ExecutionPolicy Bypass -File build.ps1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root    = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcDir  = Join-Path $root 'mod_no_camera_pan'
$zipPath = Join-Path $root 'mod_no_camera_pan.zip'

if (-not (Test-Path -LiteralPath $srcDir)) { throw "Source folder not found: $srcDir" }
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

$files = Get-ChildItem -LiteralPath $srcDir -Recurse -File
if (-not $files) { throw "No files to package under $srcDir" }

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        # Entry path = path relative to srcDir, normalized to forward slashes, no leading slash.
        $rel = $f.FullName.Substring($srcDir.Length).TrimStart('\', '/') -replace '\\', '/'
        $entry  = $zip.CreateEntry($rel, [System.IO.Compression.CompressionLevel]::Optimal)
        $inS  = [System.IO.File]::OpenRead($f.FullName)
        $outS = $entry.Open()
        try { $inS.CopyTo($outS) } finally { $outS.Dispose(); $inS.Dispose() }
        Write-Host "  added: $rel"
    }
}
finally {
    $zip.Dispose()
}

Write-Host ""
Write-Host "Built: $zipPath"

# Verify: print the final archive layout so we can confirm scripts/ is at the root.
$verify = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
Write-Host ""
Write-Host "Archive entries:"
$verify.Entries | ForEach-Object { Write-Host ("  {0}  ({1} bytes)" -f $_.FullName, $_.Length) }
$verify.Dispose()
