# Packages the GearHUD folder as GearHUD.zip, ready for the game's mods folder.
#
# Do not use Compress-Archive for this: Windows PowerShell writes "\" in the entry
# names, and the game's mod loader splits paths on "/", so it would skip the mod.

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$source = Join-Path $PSScriptRoot "GearHUD"
$zipPath = Join-Path $PSScriptRoot "GearHUD.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, "Create")
try {
    $count = 0
    foreach ($file in Get-ChildItem $source -Recurse -File) {
        $entry = "GearHUD/" + $file.FullName.Substring($source.Length + 1).Replace("\", "/")
        if ($file.Extension -eq ".gd") {
            # Comments only matter in the source. Their lines stay, blank, so that a line
            # number in a player's log is the same here.
            $text = [System.IO.File]::ReadAllText($file.FullName) -replace "`r", ""
            $text = $text -replace "(?m)^[ \t]*#.*$", "" -replace "(?m)[ \t]+$", ""
            $writer = New-Object System.IO.StreamWriter($zip.CreateEntry($entry).Open())
            $writer.Write($text)
            $writer.Dispose()
        }
        else {
            [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entry)
        }
        $count++
    }
}
finally { $zip.Dispose() }

# 7-Zip packs the same files a little tighter, if it is installed. Naming each file keeps
# folder entries out of the zip.
$sevenZip = Join-Path $env:ProgramFiles "7-Zip\7z.exe"
if (Test-Path $sevenZip) {
    $work = Join-Path ([System.IO.Path]::GetTempPath()) ("gearhud_" + [guid]::NewGuid())
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, "$work\files")
    $names = Get-ChildItem "$work\files" -Recurse -File | ForEach-Object { $_.FullName.Substring("$work\files\".Length) } | Sort-Object
    [System.IO.File]::WriteAllLines("$work\names.txt", [string[]]$names)
    Push-Location "$work\files"
    & $sevenZip a -tzip -mm=Deflate -mx=9 -mfb=258 -mpass=15 -mtm=off -mtc=off -mta=off "$work\small.zip" "@$work\names.txt" | Out-Null
    $packed = $LASTEXITCODE -eq 0
    Pop-Location
    if ($packed) { Copy-Item "$work\small.zip" $zipPath -Force }
    Remove-Item $work -Recurse -Force
}

Write-Output "Packed $count files into $zipPath"
