param(
    [Parameter(Mandatory)][string]$GameExe,
    [Parameter(Mandatory)][string]$DxilDll,
    [string]$CacheRoot = (Join-Path $env:LOCALAPPDATA 'VictoryFoxhound'),
    [switch]$Stock,
    [switch]$NativeResolution,
    [switch]$ShowProfile,
    [string]$KeysFile,
    [string]$FrameTimes,
    [ValidateSet('release', 'diag')][string]$Build = 'release',
    [hashtable]$More = @{},
    [ValidateRange(0.2, 1.0)][double]$RenderScale = 0.35,
    [ValidateRange(0, 100000)][int]$WarmUsed = 40,
    [ValidateRange(128, 2048)][int]$CardBuffersMiB = 1024,
    [ValidateRange(16, 32768)][int]$CardMinKiB = 64,
    [ValidateRange(0, 1024)][int]$CardWindowsMiB = 256
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$game = $GameExe
$base = $CacheRoot
$dxil = $DxilDll
$settings = @{
    VICTORY_DXIL = $dxil
    VICTORY_LOG = 'info'
    VICTORY_D3D12_DRED = 'light'
}
if (!$Stock) {
    # Put the title's hot buffers in VRAM and keep room for render targets.
    $settings.VICTORY_CARD_BUFFERS_MIN_KB = "$CardMinKiB"
    $settings.VICTORY_CARD_BUFFERS_MB = "$CardBuffersMiB"
    $settings.VICTORY_CARD_WINDOWS_MB = "$CardWindowsMiB"
    $settings.VICTORY_CARD_ROOM_FOR_TARGETS_MB = '1536'
    $settings.VICTORY_TEXTURE_BLOCK_MB = '32'
    $settings.VICTORY_AMBIENT_GRID = 'compact'
    $settings.VICTORY_TEXTURE_ROOM_PERCENT = '85'
    $settings.VICTORY_VRAM_HEADROOM_MB = '256'
    $settings.VICTORY_FETCH_CHECK = '1'
    $settings.VICTORY_DYNAMIC_SLOTS = '524288'
    $settings.VICTORY_BURY_LAG = '16'
    $settings.VICTORY_ASYNC_SUBMIT = '1'
    $settings.VICTORY_PIPELINE_WAIT_MS = '100'
    if (!$NativeResolution) {
        $settings.VICTORY_RENDER_SCALE = $RenderScale.ToString([Globalization.CultureInfo]::InvariantCulture)
    }
}
if ($KeysFile) { $settings.VICTORY_KEYS_FILE = $KeysFile }
if ($FrameTimes) { $settings.VICTORY_FRAME_TIMINGS_FILE = $FrameTimes }
foreach ($key in $More.Keys) { $settings[$key] = $More[$key] }
if ($ShowProfile) {
    $settings.GetEnumerator() | Sort-Object Key | Format-Table -AutoSize
    return
}
$dxil = $settings.VICTORY_DXIL
if (!(Test-Path -LiteralPath $game -PathType Leaf)) { throw "Jeu introuvable ($game)." }
if (!(Test-Path -LiteralPath $dxil -PathType Leaf)) { throw "Bibliothèque de validation DXIL introuvable ($dxil)." }
if (!(Test-Path -LiteralPath (Join-Path $repo "target\$Build\victory.exe") -PathType Leaf)) {
    throw "Le build Foxhound $Build est introuvable dans target."
}
if (Get-Process victory -ErrorAction SilentlyContinue) {
    throw 'Une session Victory est deja ouverte.'
}
$game = (Resolve-Path -LiteralPath $game).ProviderPath
$settings.VICTORY_DXIL = (Resolve-Path -LiteralPath $dxil).ProviderPath
$env:VICTORY_GAME_DIR = Split-Path $game -Parent
$env:VICTORY_CACHE_DIR = Join-Path $base 'cache'
$env:VICTORY_DATA_DIR = Join-Path $base 'data'
if (!(Test-Path -LiteralPath $env:VICTORY_DATA_DIR)) {
    New-Item -ItemType Directory -Path $env:VICTORY_DATA_DIR -Force | Out-Null
    $original = Join-Path $env:LOCALAPPDATA 'victory\data\7952987A'
    if (Test-Path -LiteralPath $original -PathType Container) {
        Copy-Item -LiteralPath $original -Destination $env:VICTORY_DATA_DIR -Recurse
    }
}
& (Join-Path $repo 'scripts\play-foxhound.ps1') -Exe $game -Build $Build -SeriesS -Dlss off -More $settings -WarmUsed $WarmUsed
exit $LASTEXITCODE
