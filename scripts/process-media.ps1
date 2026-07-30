[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('extract', 'gate', 'assemble')][string]$Action,
    [string]$ClipPath,
    [string]$Prefix,
    [string]$PreviousLast,
    [string]$NextFirst,
    [string]$ComparePath,
    [string]$AssetsDir = 'assets/raw',
    [string]$FramesDir = 'public/frames',
    [string]$MasterPath = 'assets/raw/carewell-draft-master.mp4',
    [string[]]$ClipNames = @(),
    [int]$FrameWidth = 480
)

$ErrorActionPreference = 'Stop'

$ffmpeg = (& node -p "require('ffmpeg-static')" | Out-String).Trim()
$ffprobe = (& node -p "require('ffprobe-static').path" | Out-String).Trim()
if (-not (Test-Path -LiteralPath $ffmpeg -PathType Leaf)) { throw 'Local ffmpeg binary was not found.' }
if (-not (Test-Path -LiteralPath $ffprobe -PathType Leaf)) { throw 'Local ffprobe binary was not found.' }

function Resolve-File([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "Missing ${Label}: $Path" }
    return (Resolve-Path -LiteralPath $Path).Path
}

if ($Action -eq 'extract') {
    if (-not $ClipPath -or -not $Prefix) { throw 'extract requires -ClipPath and -Prefix.' }
    $clip = Resolve-File $ClipPath 'clip'
    $prefixPath = [IO.Path]::GetFullPath((Join-Path (Get-Location) $Prefix))
    $parent = Split-Path -Parent $prefixPath
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    $first = "${prefixPath}-first.png"
    $last = "${prefixPath}-last.png"
    & $ffmpeg -y -v error -i $clip -vf 'select=eq(n\,0)' -frames:v 1 -update 1 -q:v 1 $first
    if ($LASTEXITCODE -ne 0) { throw 'First-frame extraction failed.' }
    & $ffmpeg -y -v error -sseof -0.05 -i $clip -update 1 -q:v 1 $last
    if ($LASTEXITCODE -ne 0) { throw 'Last-frame extraction failed.' }
    $probe = (& $ffprobe -v error -select_streams v -show_entries stream=width,height,nb_frames,r_frame_rate -of csv=p=0 $clip | Out-String).Trim()
    Write-Output "PROBE=$probe"
    Write-Output "FIRST=$first"
    Write-Output "LAST=$last"
    exit 0
}

if ($Action -eq 'gate') {
    if (-not $PreviousLast -or -not $NextFirst -or -not $ComparePath) {
        throw 'gate requires -PreviousLast, -NextFirst, and -ComparePath.'
    }
    $previous = Resolve-File $PreviousLast 'previous last frame'
    $next = Resolve-File $NextFirst 'next first frame'
    $compare = [IO.Path]::GetFullPath((Join-Path (Get-Location) $ComparePath))
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $compare) | Out-Null
    $priorPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $ssimOutput = (& $ffmpeg -i $previous -i $next -lavfi ssim -f null NUL 2>&1 | Out-String)
    } finally {
        $ErrorActionPreference = $priorPreference
    }
    $match = [regex]::Match($ssimOutput, 'All:([0-9.]+)')
    & $ffmpeg -y -v error -i $previous -i $next -filter_complex '[0][1]hstack' $compare
    if ($LASTEXITCODE -ne 0) { throw 'Junction comparison image failed.' }
    if (-not $match.Success) { throw "SSIM could not be parsed. Compare: $compare" }
    $score = [double]::Parse($match.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
    Write-Output "SSIM=$score"
    Write-Output "COMPARE=$compare"
    if ($score -lt 0.80) { exit 2 }
    exit 0
}

if ($ClipNames.Count -lt 2) { throw 'assemble requires at least two -ClipNames.' }
$assets = (Resolve-Path -LiteralPath $AssetsDir).Path
$frames = [IO.Path]::GetFullPath((Join-Path (Get-Location) $FramesDir))
$master = [IO.Path]::GetFullPath((Join-Path (Get-Location) $MasterPath))
New-Item -ItemType Directory -Force -Path $frames,(Split-Path -Parent $master) | Out-Null

$inputs = @()
$filterParts = @()
for ($i = 0; $i -lt $ClipNames.Count; $i++) {
    if ($ClipNames[$i] -notmatch '^[A-Za-z0-9._-]+$') { throw "Invalid clip name: $($ClipNames[$i])" }
    $clip = Resolve-File (Join-Path $assets "$($ClipNames[$i]).mp4") 'clip'
    $inputs += @('-i', $clip)
    if ($i -eq 0) { $filterParts += "[$i`:v]setpts=PTS-STARTPTS[v$i];" }
    else { $filterParts += "[$i`:v]select='gte(n\,1)',setpts=PTS-STARTPTS[v$i];" }
}
$concatInputs = (0..($ClipNames.Count - 1) | ForEach-Object { "[v$_]" }) -join ''
$filter = ($filterParts -join '') + "${concatInputs}concat=n=$($ClipNames.Count):v=1:a=0[out]"
& $ffmpeg -y -v error @inputs -filter_complex $filter -map '[out]' -fps_mode vfr -c:v libx264 -crf 16 -preset slow -pix_fmt yuv420p $master
if ($LASTEXITCODE -ne 0) { throw 'Draft master assembly failed.' }

Get-ChildItem -LiteralPath $frames -Filter 'f_*.jpg' -File -ErrorAction SilentlyContinue | Remove-Item -Force
$pattern = Join-Path $frames 'f_%04d.jpg'
& $ffmpeg -y -v error -i $master -vf "select='not(mod(n\,2))',scale=${FrameWidth}:-2" -fps_mode vfr -q:v 4 $pattern
if ($LASTEXITCODE -ne 0) { throw 'Frame extraction failed.' }

$frameFiles = @(Get-ChildItem -LiteralPath $frames -Filter 'f_*.jpg' -File | Sort-Object Name)
if ($frameFiles.Count -eq 0) { throw 'No frames were extracted.' }
$totalMiB = [math]::Round((($frameFiles | Measure-Object Length -Sum).Sum / 1MB), 1)
$sample = Join-Path $frames '.seam-sample.rgb'
try {
    & $ffmpeg -y -v error -i $frameFiles[-1].FullName -vf 'crop=iw:ih*0.12:0:ih*0.88,scale=1:1' -frames:v 1 -f rawvideo -pix_fmt rgb24 $sample
    if ($LASTEXITCODE -ne 0) { throw 'Seam colour sampling failed.' }
    $rgb = [IO.File]::ReadAllBytes($sample)
    $hex = '{0:x2}{1:x2}{2:x2}' -f $rgb[0],$rgb[1],$rgb[2]
} finally {
    if (Test-Path -LiteralPath $sample) { Remove-Item -LiteralPath $sample -Force }
}
$probe = (& $ffprobe -v error -select_streams v -show_entries stream=width,height,nb_frames,r_frame_rate -of csv=p=0 $master | Out-String).Trim()
Write-Output "MASTER=$master"
Write-Output "PROBE=$probe"
Write-Output "FRAMES=$($frameFiles.Count)"
Write-Output "FRAME_MIB=$totalMiB"
Write-Output "SEAM_HEX=#$hex"
