#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('firefox', 'librewolf', 'zen')][string]$Browser,
    [string]$BrowserDir
)

$ErrorActionPreference = 'Stop'

$app = switch ($Browser) {
    'firefox' { @{ Exe = 'firefox.exe'; Name = 'Firefox'; Directories = @('Mozilla Firefox', 'Firefox Developer Edition', 'Firefox Nightly') } }
    'librewolf' { @{ Exe = 'librewolf.exe'; Name = 'LibreWolf'; Directories = @('LibreWolf') } }
    'zen' { @{ Exe = 'zen.exe'; Name = 'Zen'; Directories = @('Zen Browser', 'Zen', 'Zen Browser Twilight') } }
}

function Test-BrowserDirectory([string]$Path) {
    (Test-Path -LiteralPath (Join-Path $Path 'omni.ja') -PathType Leaf) -and
    (Test-Path -LiteralPath (Join-Path $Path $app.Exe) -PathType Leaf)
}

if (!$BrowserDir) {
    $programRoots = @($env:ProgramFiles, ${env:ProgramFiles(x86)})
    if ($env:LOCALAPPDATA) { $programRoots += @($env:LOCALAPPDATA, (Join-Path $env:LOCALAPPDATA 'Programs')) }
    $candidates = @(
        foreach ($programRoot in ($programRoots | Where-Object { $_ } | Select-Object -Unique)) {
            foreach ($name in $app.Directories) {
                $candidate = Join-Path $programRoot $name
                if (Test-BrowserDirectory $candidate) { $candidate }
            }
        }
    )
    if ($candidates.Count -ne 1) {
        if ($candidates) { $candidates | Write-Host }
        throw "Pass -BrowserDir with the directory containing $($app.Exe)."
    }
    $BrowserDir = $candidates[0]
}

$root = (Get-Item -LiteralPath $BrowserDir).FullName
if (!(Test-BrowserDirectory $root)) { throw "Not a supported $($app.Name) installation: $root" }
$librewolf = $Browser -eq 'librewolf'
if ($librewolf -and !(Test-Path -LiteralPath (Join-Path $root 'librewolf.cfg') -PathType Leaf)) {
    throw "LibreWolf configuration is missing from $root."
}

$prefDir = Join-Path $root 'defaults\pref'
$prefName = 'middle-click-unload.js'
$configName = 'middle-click-unload.cfg'
$sourceDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'autoconfig'
$conflict = '^[\t ]*(?:pref|sticky_pref|lockPref|defaultPref)\s*\(\s*["''](?:general\.config\.(?:filename|sandbox_enabled)|autoadmin\.global_config_url)["'']'
foreach ($directory in @($prefDir, (Join-Path $root 'defaults\preferences'), (Join-Path $root 'browser\defaults\preferences'))) {
    if (!(Test-Path -LiteralPath $directory -PathType Container)) { continue }
    foreach ($file in (Get-ChildItem -LiteralPath $directory -Filter '*.js' -File -Force)) {
        if ($file.FullName -eq (Join-Path $prefDir $prefName)) { continue }
        $settings = @(Select-String -LiteralPath $file.FullName -Pattern $conflict)
        if ($librewolf) {
            $settings = @($settings | Where-Object {
                $_.Line -notmatch 'general\.config\.filename["'']\s*,\s*["'']librewolf\.cfg["'']' -and
                $_.Line -notmatch 'general\.config\.sandbox_enabled["'']\s*,\s*true\b'
            })
        }
        if ($settings) { throw "Existing AutoConfig settings were found in $($file.FullName)." }
    }
}

$files = @(
    [pscustomobject]@{ Source = (Join-Path $sourceDir $configName); Target = (Join-Path $root $configName); Name = $configName; Stage = $null; Backup = $null; Applied = $false }
    [pscustomobject]@{ Source = (Join-Path $sourceDir $prefName); Target = (Join-Path $prefDir $prefName); Name = $prefName; Stage = $null; Backup = $null; Applied = $false }
)
foreach ($file in $files) {
    if (!(Test-Path -LiteralPath $file.Source -PathType Leaf)) { throw "Missing package file: $($file.Source)" }
    $bytes = [IO.File]::ReadAllBytes($file.Source)
    if ($bytes.Length -lt 2 -or $bytes[0] -ne 47 -or $bytes[1] -ne 47 -or $bytes -contains 13) {
        throw "AutoConfig files require a leading comment and LF line endings: $($file.Source)"
    }
    $existing = Get-Item -LiteralPath $file.Target -Force -ErrorAction SilentlyContinue
    if ($existing -and ($existing.PSIsContainer -or ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
        throw "Destination is not a regular file: $($file.Target)"
    }
}

$changes = @($files | Where-Object {
    !(Test-Path -LiteralPath $_.Target) -or
    (Get-FileHash -LiteralPath $_.Source).Hash -ne (Get-FileHash -LiteralPath $_.Target).Hash
})
if (!$changes) {
    Write-Output "Already installed in $root."
    return
}

$backupDir = $null
try {
    [void][IO.Directory]::CreateDirectory($prefDir)
    foreach ($file in $changes) {
        $file.Stage = $file.Target + '.stage-' + [Guid]::NewGuid().ToString('N')
        [IO.File]::Copy($file.Source, $file.Stage)
        if (Test-Path -LiteralPath $file.Target) {
            if (!$backupDir) {
                $backupName = 'two-step-tab-unloader.backup.' + [Guid]::NewGuid().ToString('N')
                $backupDir = Join-Path $root $backupName
                [void][IO.Directory]::CreateDirectory($backupDir)
            }
            $file.Backup = Join-Path $backupDir $file.Name
            [IO.File]::Copy($file.Target, $file.Backup)
        }
    }
    foreach ($file in $changes) {
        if ($file.Backup) {
            [IO.File]::Replace($file.Stage, $file.Target, [NullString]::Value)
        } else {
            [IO.File]::Move($file.Stage, $file.Target)
        }
        $file.Applied = $true
    }
} catch {
    # Disable the loader first if a partially applied installation must be rolled back.
    [Array]::Reverse($changes)
    foreach ($file in $changes) {
        if (!$file.Applied) { continue }
        if ($file.Backup) {
            [IO.File]::Copy($file.Backup, $file.Stage)
            [IO.File]::Replace($file.Stage, $file.Target, [NullString]::Value)
        } else {
            [IO.File]::Delete($file.Target)
        }
    }
    throw
} finally {
    foreach ($file in $changes) {
        if ($file.Stage) { [IO.File]::Delete($file.Stage) }
    }
}

Write-Output "Installed in $root. Restart the browser to apply it."
if ($backupDir) { Write-Output "Backup: $backupDir" }
