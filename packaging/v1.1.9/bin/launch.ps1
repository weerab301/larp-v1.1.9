# Starts the game with the program in this folder, in its window, and waits for it to end. Started by
# series-x.cmd (the game sees an Xbox Series X) and series-s.cmd (which passes -SeriesS); both hand on
# -Intro, which keeps the game's intro video.
#
# The game's folder and the options are read from options.ini in the package's folder (options.ps1;
# configure.cmd writes the folder, the output size and the add-ons into it), at each launch. The
# shader cache, the game's saves and settings, and the log stay there too: cache\, data\,
# logs\play.log (written anew at each launch). Nothing is asked and nothing is downloaded here:
# Streamline's libraries are configure.cmd's to fetch, and the game starts without them.
#
# Keys: controls.ini beside options.ini if there is one (copy controls.example.ini), else the
# original larp's bindings.ini there.
param([switch]$Intro, [switch]$SeriesS)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin

. (Join-Path $bin 'options.ps1')
. (Join-Path $bin 'libraries.ps1')
$ini = Join-Path $here 'options.ini'
# An older package's game-dir.txt: its folder moves into options.ini once.
$oldGameFile = Join-Path $here 'game-dir.txt'
$opt = Read-Options $ini
if (-not $opt['game_dir'] -and (Test-Path -LiteralPath $oldGameFile)) {
    $old = (Get-Content -LiteralPath $oldGameFile -TotalCount 1).Trim()
    if ($old -and (Test-Path -LiteralPath (Join-Path $old 'game_scarlett_master.exe'))) {
        Set-Option $ini 'game_dir' $old
        $opt = Read-Options $ini
        Write-Host "game folder taken from game-dir.txt into options.ini: $old"
    }
}
$owned = @(Get-OwnedAddons $opt['licenses'] $ini)

if (-not $opt['game_dir']) { throw "no game folder in ${ini}: run configure.cmd first" }
$title = Join-Path $opt['game_dir'] 'game_scarlett_master.exe'
if (-not (Test-Path -LiteralPath $title)) { throw "no game at ${title}: run configure.cmd again" }

# Only these switches: none taken over from the shell this is started in.
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = Join-Path $here 'cache'
$env:LARP_DATA_DIR = Join-Path $here 'data'
$env:LARP_FRAME_RATE = $opt['frame_rate']
# The output size the game renders at; without the variable the game keeps the one its settings hold.
if ($opt['resolution'] -ne 'default') { $env:LARP_RESOLUTION = $opt['resolution'] }
# DLSS's and FSR's libraries, in bin\dlss and bin\fsr.
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
# Pads: sdl reads every pad SDL3.dll sees (XInput's, DualShock 4, DualSense, several at once);
# xinput keeps this fork's own XInput and DualSense reader (SDL3.dll is then not loaded).
if ($opt['pads'] -eq 'sdl') { $env:LARP_SDL_PATH = $bin } else { $env:LARP_SDL_PATH = Join-Path $bin 'no-sdl' }
# The add-ons owned on the user's own Xbox account.
if ($owned.Count) { $env:LARP_OWNED = ($owned | ForEach-Object { $Addons[$_].id }) -join ',' }

# DLSS frame generation: through NVIDIA Streamline (bin\streamline, from configure.cmd), or this
# fork's own NGX path. auto: Streamline when its files are there.
$slDir = Join-Path $bin 'streamline'
$slThere = @(Get-LibrarySets | Where-Object { $_.name -eq 'streamline' } | ForEach-Object { Get-MissingFiles $bin $_ }).Count -eq 0
$fg = switch ($opt['dlss_fg']) {
    'streamline' { 'streamline' }
    'larp' { 'larp' }
    default { if ($slThere) { 'streamline' } else { 'larp' } }
}
if ($fg -eq 'streamline') {
    if (-not $slThere) { Write-Warning "dlss_fg = streamline, but Streamline is not in ${slDir}: run configure.cmd to download it" }
    $env:LARP_FG_BACKEND = 'streamline'
    $env:LARP_STREAMLINE_DIR = $slDir
}

# Mouse and keyboard. controls.ini wins; without it the original larp's bindings.ini is read
# (its NativeAim, AimSensitivity and MenuMouse lines too).
$controls = Join-Path $here 'controls.ini'
$bindings = Join-Path $here 'bindings.ini'
$useBindings = (-not (Test-Path -LiteralPath $controls)) -and (Test-Path -LiteralPath $bindings)
if ($useBindings) { $env:LARP_MNK_BINDINGS = $bindings }
$aim = $opt['mouse_aim']
if ($useBindings) {
    $native = Get-BindingValue $bindings 'NativeAim' ''
    if ($native -eq '1') { $aim = 'native' } elseif ($native -eq '0') { $aim = 'stick' }
    $aimSens = Get-BindingValue $bindings 'AimSensitivity' ''
    if ($aimSens) { $env:LARP_MOUSE_CAMERA_SENS = $aimSens }
    if ((Get-BindingValue $bindings 'MenuMouse' '1') -eq '0') {
        $env:LARP_MENU_MOUSE = '0'
        $env:LARP_MAP_MOUSE = '0'
    }
}
# 1:1 aiming through the game's own camera; stick: the mouse turns the right stick.
if ($aim -eq 'native') { $env:LARP_MOUSE_CAMERA = 'direct' }

# This fork's own defaults.
$env:LARP_DS_TRIGGERS = '1'
$env:LARP_PROMPTS = 'auto'
$env:LARP_TRAINER = '1'
# Optional: uncomment to enable MFGUnlocker (DLSS FG on RTX 30-series) or HDR10 output:
# $env:LARP_MFG_UNLOCKER = '1'
# $env:LARP_HDR = '1'

$logs = Join-Path $here 'logs'
New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
$log = Join-Path $logs 'play.log'
Set-Location $here
$args_ = @('run', "`"$title`"", '--execute')
if ($SeriesS) { $args_ += @('--console', 'series-s') }
if ($opt['stream_budget'] -ne 'default') { $args_ += @('--stream-budget', $opt['stream_budget']) }
$args_ += '--'
if (-not $Intro) { $args_ += '-skipToIIS' }
Write-Host "game: $title, as an Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })"
Write-Host "options.ini: $($opt['frame_rate']) frames a second, output size $($opt['resolution']), stream budget $($opt['stream_budget']), add-ons owned: $(if ($owned.Count) { $owned -join ', ' } else { 'none' })"
Write-Host "mouse: $(if ($aim -eq 'native') { '1:1 aim' } else { 'right stick' }), keys from $(if (Test-Path -LiteralPath $controls) { 'controls.ini' } elseif ($useBindings) { 'bindings.ini' } else { 'the defaults' }); DLSS frame generation through $(if ($fg -eq 'streamline') { 'Streamline' } else { "larp's own path" })"
Write-Host "log:  $log"
$p = Start-Process -FilePath (Join-Path $bin 'larp.exe') -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
$p.WaitForExit()
Get-Content "$log.err" | Add-Content $log
Remove-Item -LiteralPath "$log.err"
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode
