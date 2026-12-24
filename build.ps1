# Builds blotch.exe with the installed Blood, or with portable tools when their folder has an env.ps1.
# That folder is D:\blood-tools, or the one BLOOD_TOOLS names.
$ErrorActionPreference = 'Stop'
$tools = if ($env:BLOOD_TOOLS) { $env:BLOOD_TOOLS } else { 'D:\blood-tools' }
if (Test-Path "$tools\env.ps1") { . "$tools\env.ps1" }
if (-not (Get-Command blood -ErrorAction SilentlyContinue)) {
    Write-Host 'Blood is not installed, or this window was opened before it was. README.md says how to install it.'
    exit 1
}
Set-Location $PSScriptRoot
$exe = "$PSScriptRoot\blotch.exe"

# After quitting, blotch waits for its shortcut. That run would keep the file from being replaced.
Get-CimInstance Win32_Process -Filter "name = 'blotch.exe'" |
    Where-Object { $_.ExecutablePath -eq $exe -and $_.CommandLine -like '*--wait*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force; Wait-Process -Id $_.ProcessId -ErrorAction SilentlyContinue }

# Downloads the packages in package.lock, unless they are there already.
& blood pkg fetch
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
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

# Blood has no way to give a program an icon, which Task Manager, the taskbar and Explorer show.
Add-Type -Namespace Blotch -Name Resources -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern IntPtr BeginUpdateResourceW(string file, bool deleteOthers);
[DllImport("kernel32.dll", SetLastError = true)]
public static extern bool UpdateResourceW(IntPtr update, IntPtr type, IntPtr name, ushort language, byte[] data, int size);
[DllImport("kernel32.dll", SetLastError = true)]
public static extern bool EndUpdateResourceW(IntPtr update, bool discard);
'@
$iconType = 3
$iconGroupType = 14
$icon = [IO.File]::ReadAllBytes("$PSScriptRoot\assets\blotch.ico")
$count = [BitConverter]::ToUInt16($icon, 4)
# The program lists its pictures as the file does, but by number instead of by place in the file.
$group = New-Object byte[] (6 + 14 * $count)
[Array]::Copy($icon, $group, 6)
$update = [Blotch.Resources]::BeginUpdateResourceW($exe, $false)
if ($update -eq [IntPtr]::Zero) { throw "Cannot open $exe to add its icon" }
$added = $true
for ($i = 0; $i -lt $count; $i++) {
    $entry = 6 + 16 * $i
    $picture = New-Object byte[] ([BitConverter]::ToInt32($icon, $entry + 8))
    [Array]::Copy($icon, [BitConverter]::ToInt32($icon, $entry + 12), $picture, 0, $picture.Length)
    $added = [Blotch.Resources]::UpdateResourceW($update, $iconType, $i + 1, 0, $picture, $picture.Length) -and $added
    [Array]::Copy($icon, $entry, $group, 6 + 14 * $i, 12)
    [BitConverter]::GetBytes([uint16]($i + 1)).CopyTo($group, 6 + 14 * $i + 12)
}
$added = [Blotch.Resources]::UpdateResourceW($update, $iconGroupType, 1, 0, $group, $group.Length) -and $added
if (-not [Blotch.Resources]::EndUpdateResourceW($update, -not $added) -or -not $added) { throw "Cannot add the icon to $exe" }
