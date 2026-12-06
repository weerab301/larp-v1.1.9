# Sets the package up, and changes its setup when run again. Started by configure.cmd. In turn:
#
# 1. The game's folder (the one holding game_scarlett_master.exe). Asked for only while options.ini
#    names no folder with the game in it (an older package's game-dir.txt is taken over).
# 2. The output size and the add-ons owned. Enter keeps what options.ini has.
#    All three are written into options.ini in the package's folder, on its `game_dir`,
#    `resolution` and `licenses` lines (options.ps1).
# 3. DLSS's, Streamline's and FSR's libraries: each set that is not in bin\ is asked about and
#    downloaded on a yes (libraries.ps1). This package carries DLSS and FSR; Streamline is asked about.
# 4. NVIDIA's shader heap setting in the driver's profile for bin\larp.exe (`larp nv-profile`), as
#    administrator after a yes where it is not set yet.
#
#   configure.cmd
#   configure.cmd -GameDir D:\GTA6     names the folder, also where one is already named
param([string]$GameDir)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin
. (Join-Path $bin 'options.ps1')
. (Join-Path $bin 'libraries.ps1')

# One of $Items (each a value and what it is) by its number; Enter keeps $Now.
function Read-Choice([string]$Title, [object[]]$Items, [string]$Now) {
    Write-Host ''
    Write-Host "$Title (now: $Now)"
    for ($i = 0; $i -lt $Items.Count; $i++) {
        Write-Host ('  {0}  {1,-11}{2}' -f ($i + 1), $Items[$i].value, $Items[$i].what)
    }
    while ($true) {
        $answer = Read-Host "Number, or Enter to keep $Now"
        $answer = "$answer".Trim()
        if (-not $answer) { return $Now }
        $n = 0
        if ([int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $Items.Count) { return $Items[$n - 1].value }
        Write-Host "  not a number from 1 to $($Items.Count)"
    }
}

$ini = Join-Path $here 'options.ini'
$opt = Read-Options $ini

# 1. The game's folder.
$exe = 'game_scarlett_master.exe'
$known = ''
if (-not $GameDir) {
    $known = $opt['game_dir']
    $oldGameFile = Join-Path $here 'game-dir.txt'
    if (-not $known -and (Test-Path -LiteralPath $oldGameFile)) {
        $known = (Get-Content -LiteralPath $oldGameFile -TotalCount 1).Trim()
        if ($known) { Write-Host "game-dir.txt names $known" }
    }
}
if ($known -and -not (Test-Path -LiteralPath (Join-Path $known $exe))) {
    Write-Host "the game's folder $known has no $exe"
    $known = ''
}
if ($known) {
    if ($known -ne $opt['game_dir']) { Set-Option $ini 'game_dir' $known }
    Write-Host "game folder: $known (configure.cmd -GameDir <folder> names another)"
} else {
    if (-not $GameDir) { $GameDir = Read-Host "Folder of the game (the one with $exe)" }
    $GameDir = $GameDir.Trim().Trim('"')
    if (-not $GameDir -or -not (Test-Path -LiteralPath (Join-Path $GameDir $exe))) {
        throw "no $exe in $GameDir"
    }
    $GameDir = (Resolve-Path -LiteralPath $GameDir).Path
    Set-Option $ini 'game_dir' $GameDir
    Write-Host "game folder: $GameDir"
}

# 2. The output size and the add-ons.
$sizes = @(@{ value = 'default'; what = "the size the game's own settings hold" })
$sizes += $Resolutions | ForEach-Object { @{ value = $_; what = '' } }
$resolution = Read-Choice 'Output size the game renders at' $sizes $opt['resolution']
if ($resolution -ne $opt['resolution']) { Set-Option $ini 'resolution' $resolution }

$owned = @(
    @{ value = 'all'; what = 'every one below' }
    @{ value = 'none'; what = '' }
)
$owned += $Addons.Keys | ForEach-Object { @{ value = $_; what = $Addons[$_].what } }
$licenses = Read-Choice 'Add-ons you own on your own Xbox account' $owned $opt['licenses']
if ($licenses -ne $opt['licenses']) { Set-Option $ini 'licenses' $licenses }
Write-Host ''
Write-Host "options.ini: resolution = $resolution, licenses = $licenses"

# 3. The libraries the package does not carry.
Get-UpscalerLibraries $bin

# 4. NVIDIA's shader heap for bin\larp.exe (`larp nv-profile`: without --mb it says what is set; it
#    fails where there is no NVIDIA driver). The driver's settings are written only by an
#    administrator, so where the heap is not set yet it runs again as one, after a yes, with
#    Windows' own prompt.
Write-Host ''
$larp = Join-Path $bin 'larp.exe'
# (Windows PowerShell 5.1 turns a native program's error output into errors, which 'Stop' would
# throw: read it with 'Continue'.)
$ErrorActionPreference = 'Continue'
$status = @(& $larp nv-profile 2>&1 | ForEach-Object { "$_" })
$nvExit = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($nvExit -ne 0) {
    Write-Host 'NVIDIA shader heap: no NVIDIA driver here (nothing to set)'
} else {
    $status | ForEach-Object { Write-Host $_ }
    if ($status -match 'not set|512 MiB') {
        $mb = Read-Host 'Set the shader heap now? 2048 for 12 GB+ cards, 1024 for 8 GB cards, n to skip [2048/1024/n]'
        $mb = "$mb".Trim()
        if (-not $mb) { $mb = '2048' }
        if ($mb -match '^\s*n') {
            Write-Host 'not set; configure.cmd asks again (or the F10 menu sets it)'
        } elseif ($mb -notin '1024', '2048') {
            Write-Warning "not set: $mb is not 1024 or 2048; configure.cmd asks again"
        } else {
            try {
                $p = Start-Process -FilePath $larp -ArgumentList 'nv-profile', '--mb', $mb -Verb RunAs -Wait -PassThru -WindowStyle Hidden
                if ($p.ExitCode -ne 0) { Write-Warning "larp nv-profile --mb $mb as administrator: exit code $($p.ExitCode)" }
                & $larp nv-profile
            } catch {
                Write-Warning "not set: $($_.Exception.Message). configure.cmd asks again."
            }
        }
    }
}

Write-Host ''
Write-Host 'now start series-x.cmd or series-s.cmd'
