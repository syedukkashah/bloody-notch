# Builds blotch.exe. Tools live in D:\blood-tools; set BLOOD_TOOLS to use another folder.
$ErrorActionPreference = 'Stop'
$tools = if ($env:BLOOD_TOOLS) { $env:BLOOD_TOOLS } else { 'D:\blood-tools' }
. "$tools\env.ps1"
Set-Location $PSScriptRoot
$exe = "$PSScriptRoot\blotch.exe"

& blood build blotch.main -o $exe
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Blood 0.0.22 only builds console programs, which open a terminal window. Mark this one as a
# desktop program instead. Later versions accept "-Wl,/SUBSYSTEM:WINDOWS" in package.blood.
$file = [IO.File]::Open($exe, 'Open', 'ReadWrite')
try {
    $reader = New-Object IO.BinaryReader $file
    $file.Position = 0x3C
    $pe = $reader.ReadUInt32()
    $file.Position = $pe
    if ($reader.ReadUInt32() -ne 0x4550) { throw "$exe is not a Windows program" }
    $file.Position = $pe + 24 + 68
    $file.WriteByte(2)
    $file.WriteByte(0)
} finally { $file.Close() }
