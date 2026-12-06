# options.ini of the package's folder: its keys, the values each takes, and reading and writing it.
# Dot-sourced by launch.ps1, which starts the game with them, and by configure.ps1, which asks for
# the game's folder, the output size and the add-ons.
#
# The file is `key = value` lines; `;` or `#` starts a comment. A key left out has the value here.
# It is read and written as UTF-8, so a folder's name keeps its characters.
$OptionDefaults = [ordered]@{
    game_dir      = ''
    frame_rate    = '60'
    resolution    = 'default'
    stream_budget = 'default'
    licenses      = 'all'
    mouse_aim     = 'native'
    dlss_fg       = 'auto'
    pads          = 'sdl'
}
# The output sizes the game has a display mode for: what the program's LARP_RESOLUTION takes
# (5120x1440 and 3440x1440 are this fork's native ultrawide outputs).
$Resolutions = '3840x2160', '5120x1440', '3440x1440', '2560x1440', '1920x1080', '1664x936', '1280x720'
# The add-ons by name: the store id the game asks about, and what it is.
$Addons = [ordered]@{
    ultimate = @{ id = '9PN4LLBR8RCH'; what = 'the Ultimate Edition Upgrade' }
    vcp      = @{ id = '9PLVSSH8849X'; what = 'the Vice City Pack' }
}

# The names of the add-ons a `licenses` value says are owned: none, all, or names separated by commas.
function Get-OwnedAddons([string]$Value, [string]$Ini) {
    $names = @(switch ($Value) {
            'none' { }
            'all' { $Addons.Keys }
            default { $_ -split ',' | ForEach-Object { $_.Trim() } }
        })
    foreach ($n in $names) {
        if (-not $Addons.Contains($n)) {
            throw "${Ini}: licenses is none, all, or names of $($Addons.Keys -join ', ') separated by commas, not $Value"
        }
    }
    @($names | Select-Object -Unique)
}

# The options of $Ini as a table by key, every value checked but the game's folder, which may not
# be set yet: launch.ps1 and configure.ps1 look for the game in it.
function Read-Options([string]$Ini) {
    $opt = @{}
    foreach ($k in $OptionDefaults.Keys) { $opt[$k] = $OptionDefaults[$k] }
    if (Test-Path -LiteralPath $Ini) {
        foreach ($line in Get-Content -LiteralPath $Ini -Encoding UTF8) {
            $t = $line.Trim()
            if (-not $t -or $t -match '^[;#]') { continue }
            $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim() }
            $k = $k.ToLowerInvariant()
            if ($null -eq $v -or -not $opt.ContainsKey($k)) { throw "${Ini}: not an option: $line" }
            # The folder's name is the rest of its line as written (it may hold a ; or a #); any
            # other value ends where a comment starts.
            if ($k -eq 'game_dir') { $v = $v.Trim('"') } else { $v = ($v -replace '[;#].*$', '').Trim().ToLowerInvariant() }
            $opt[$k] = $v
        }
    }
    if ($opt['frame_rate'] -notin '30', '40', '60') {
        throw "${Ini}: frame_rate is 30, 40 or 60, not $($opt['frame_rate'])"
    }
    if ($opt['resolution'] -ne 'default' -and $opt['resolution'] -notin $Resolutions) {
        throw "${Ini}: resolution is default or one of $($Resolutions -join ', '), not $($opt['resolution'])"
    }
    if ($opt['stream_budget'] -notmatch '^(default|[1-9][0-9]{0,6})$') {
        throw "${Ini}: stream_budget is default or a number of MB (as 2000), not $($opt['stream_budget'])"
    }
    if ($opt['mouse_aim'] -notin 'native', 'stick') {
        throw "${Ini}: mouse_aim is native or stick, not $($opt['mouse_aim'])"
    }
    if ($opt['dlss_fg'] -notin 'auto', 'streamline', 'larp') {
        throw "${Ini}: dlss_fg is auto, streamline or larp, not $($opt['dlss_fg'])"
    }
    if ($opt['pads'] -notin 'sdl', 'xinput') {
        throw "${Ini}: pads is sdl or xinput, not $($opt['pads'])"
    }
    $null = Get-OwnedAddons $opt['licenses'] $Ini
    $opt
}

# Writes `key = value` into $Ini in place of the key's line, every other line and comment kept; a key
# the file does not have goes at its end.
function Set-Option([string]$Ini, [string]$Key, [string]$Value) {
    $lines = @(if (Test-Path -LiteralPath $Ini) { Get-Content -LiteralPath $Ini -Encoding UTF8 })
    $at = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "^\s*$([regex]::Escape($Key))\s*=") { $at = $i }
    }
    if ($at -ge 0) { $lines[$at] = "$Key = $Value" } else { $lines += "$Key = $Value" }
    $lines | Set-Content -LiteralPath $Ini -Encoding UTF8
}

# A `Key = value` of the original larp's bindings.ini ($Path), as written; $Default without the
# file or the key. Keys are matched without regard to case.
function Get-BindingValue([string]$Path, [string]$Key, [string]$Default) {
    if (-not (Test-Path -LiteralPath $Path)) { return $Default }
    foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8) {
        $t = ($line -replace '[;#].*$', '').Trim()
        if ($t -match "^$([regex]::Escape($Key))\s*=\s*(.+)$") { return $Matches[1].Trim() }
    }
    $Default
}
