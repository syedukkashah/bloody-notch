# Installs blotch on Windows for the current user and starts it with Windows.
#
#   irm https://raw.githubusercontent.com/syedukkashah/blotch/master/install.ps1 | iex
#
# `install.ps1 -Uninstall` removes it. blotch itself runs `install.ps1 -Update v1.2.3` when that
# version is released.
param([string]$Update, [switch]$Uninstall)

function Install-Blotch([string]$Update, [bool]$Uninstall) {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $releases = 'https://github.com/syedukkashah/blotch/releases'
    $release = if ($Update) { "$releases/download/$Update" } else { "$releases/latest/download" }
    $name = 'blotch-windows-x86_64.zip'
    $folder = "$env:LOCALAPPDATA\blotch"
    $links = "$([Environment]::GetFolderPath('Startup'))\blotch.lnk", "$([Environment]::GetFolderPath('Programs'))\blotch.lnk"

    # Ends this user's blotch and tells how it was running: 'notch', 'wait' (for its shortcut) or nothing.
    function Stop-Blotch {
        $session = (Get-Process -Id $PID).SessionId
        $runs = @(Get-CimInstance Win32_Process -Filter "name = 'blotch.exe' and SessionId = $session")
        foreach ($run in $runs) {
            Stop-Process -Id $run.ProcessId -Force -ErrorAction SilentlyContinue
            Wait-Process -Id $run.ProcessId -Timeout 10 -ErrorAction SilentlyContinue
        }
        if ($runs | Where-Object { $_.CommandLine -notlike '*--wait*' }) { 'notch' } elseif ($runs) { 'wait' }
    }

    # Puts the file $from at $to. Windows can hold on to a font or a program for a while after blotch
    # has ended. Such a file cannot be overwritten, but it can be moved aside.
    function Set-File([string]$from, [string]$to) {
        if (Test-Path $to) {
            if ((Get-FileHash $from).Hash -eq (Get-FileHash $to).Hash) { return }
        }
        $null = New-Item -ItemType Directory (Split-Path $to) -Force
        Copy-Item $from "$to.new" -Force
        for ($try = 1; ; $try++) {
            try {
                if (Test-Path $to) { Move-Item $to "$to.$([guid]::NewGuid()).old" }
                Move-Item "$to.new" $to
                return
            } catch {
                if ($try -eq 20) { throw }
                Start-Sleep -Milliseconds 250
            }
        }
    }

    if ($Uninstall) {
        $null = Stop-Blotch
        foreach ($path in @($folder) + $links) { if (Test-Path $path) { Remove-Item $path -Recurse -Force } }
        Write-Host "Removed blotch. Its settings are still in $env:APPDATA\blotch."
        return
    }

    $work = Join-Path ([IO.Path]::GetTempPath()) "blotch-$([guid]::NewGuid())"
    $null = New-Item -ItemType Directory $work
    try {
        if (-not $Update) { Write-Host 'Downloading blotch' }
        foreach ($file in $name, "$name.sha256") {
            & "$env:SystemRoot\System32\curl.exe" --disable -fsSL --proto '=https' -o "$work\$file" "$release/$file"
            if ($LASTEXITCODE -ne 0) { throw "Could not download $release/$file" }
        }
        $expected = (Get-Content "$work\$name.sha256" -Raw).Split(' ')[0]
        if ((Get-FileHash "$work\$name" -Algorithm SHA256).Hash -ne $expected) { throw 'The download is damaged.' }
        Expand-Archive "$work\$name" $work
        $new = "$work\blotch"
        # Without this check, a wrongly packed release would be installed again and again.
        if ($Update -and (Get-Content "$new\version.txt" -Raw).Trim() -ne $Update) { throw "The download is not $Update." }

        $null = New-Item -ItemType Directory $folder -Force
        # blotch reads this when it starts, so that it does not try again and again if this fails.
        if ($Update) { Set-Content "$folder\tried.txt" $Update }
        $was = Stop-Blotch
        try {
            Get-ChildItem $folder -Recurse -Filter *.old | Remove-Item -Force -ErrorAction SilentlyContinue
            # The version comes last, so that an update that was cut short is tried again.
            $files = Get-ChildItem $new -Recurse -File | Sort-Object { $_.Name -eq 'version.txt' }
            foreach ($file in $files) { Set-File $file.FullName ($folder + $file.FullName.Substring($new.Length)) }
        } finally {
            if ($Update -and $was -eq 'notch') { Start-Process "$folder\blotch.exe" -WorkingDirectory $env:USERPROFILE }
            if ($Update -and $was -eq 'wait') { Start-Process "$folder\blotch.exe" '--wait' -WorkingDirectory $env:USERPROFILE }
        }
        if ($Update) { return }

        $shell = New-Object -ComObject WScript.Shell
        foreach ($path in $links) {
            $link = $shell.CreateShortcut($path)
            $link.TargetPath = "$folder\blotch.exe"
            $link.WorkingDirectory = $env:USERPROFILE
            $link.Save()
        }
        Start-Process "$folder\blotch.exe" -WorkingDirectory $env:USERPROFILE
        Write-Host "Installed blotch in $folder. It starts with Windows and keeps itself up to date."
    } finally { Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue }
}

Install-Blotch $Update $Uninstall
