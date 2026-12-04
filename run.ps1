param(
    [Parameter(Position = 0)]
    [string]$Arg1,

    [Parameter(Position = 1)]
    [string]$Arg2,

    [string]$Year,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ProgramArgs
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$BuildDir = Join-Path $Root "build"

# Parse optional year + day arguments:
#   .\run                 -> latest year, latest day
#   .\run 1               -> latest year, day1
#   .\run 2026            -> year 2026, latest day
#   .\run 2026 1          -> year 2026, day1
#   .\run 1 -Year 2026    -> year 2026, day1
$Day = $null
if (-not $Year -and $Arg1 -match '^\d{4}$') {
    $Year = $Arg1
    $Day = $Arg2
} else {
    $Day = $Arg1
    if ($Arg2) {
        $ProgramArgs = @($Arg2) + @($ProgramArgs)
    }
}

# Pick the latest 4-digit year folder if no year was specified
if (-not $Year) {
    $latestYear = Get-ChildItem -Path $Root -Directory |
        Where-Object { $_.Name -match '^\d{4}$' } |
        Sort-Object { [int]$_.Name } -Descending |
        Select-Object -First 1

    if (-not $latestYear) {
        Write-Error "No year folders (e.g. 2026) found in $Root"
        exit 1
    }
    $Year = $latestYear.Name
}

$YearDir = Join-Path $Root $Year
$DaysDir = Join-Path $YearDir "days"
if (-not (Test-Path $DaysDir)) {
    Write-Error "Days directory not found: $DaysDir"
    exit 1
}

# Determine which day to build
if (-not $Day) {
    $latestDay = Get-ChildItem -Path $DaysDir -Filter "day*.cpp" |
        Where-Object { $_.BaseName -match '^day(0?[1-9]|[12][0-9]|3[01])$' } |
        Sort-Object { [int]($_.BaseName -replace '^day', '') } -Descending |
        Select-Object -First 1

    if (-not $latestDay) {
        Write-Error "No day<n>.cpp files found in $DaysDir"
        exit 1
    }
    $DayName = $latestDay.BaseName
} else {
    $clean = $Day -replace '\.cpp$', ''
    if ($clean -match '^day') {
        $DayName = $clean
    } else {
        $DayName = "day$clean"
    }
}

$SourceFile = Join-Path $DaysDir "$DayName.cpp"
if (-not (Test-Path $SourceFile)) {
    Write-Error "Source file not found: $SourceFile"
    exit 1
}

$Target = "${Year}_${DayName}"

if (-not (Get-Command cmake -ErrorAction SilentlyContinue)) {
    Write-Error "cmake not found on PATH. Install with: scoop install cmake ninja (then open a new terminal)"
    exit 1
}

# Configure CMake on first run, or reconfigure if this target is brand new
$CacheFile = Join-Path $BuildDir "CMakeCache.txt"
if (-not (Test-Path $CacheFile)) {
    $genArgs = @()
    if (Get-Command ninja -ErrorAction SilentlyContinue) {
        $genArgs = @("-G", "Ninja")
    } elseif (Get-Command mingw32-make -ErrorAction SilentlyContinue) {
        $genArgs = @("-G", "MinGW Makefiles")
    }
    cmake -S $Root -B $BuildDir @genArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} else {
    $NinjaFile = Join-Path $BuildDir "build.ninja"
    $NeedsReconfigure = $false
    if (Test-Path $NinjaFile) {
        if (-not (Select-String -Path $NinjaFile -Pattern "^\s*build\s+$([regex]::Escape($Target))(\.exe)?:" -Quiet)) {
            $NeedsReconfigure = $true
        }
    } elseif (-not (Test-Path (Join-Path $BuildDir "$Target.vcxproj")) -and
              -not (Test-Path (Join-Path (Join-Path $BuildDir "CMakeFiles") "$Target.dir"))) {
        $NeedsReconfigure = $true
    }

    if ($NeedsReconfigure) {
        cmake -S $Root -B $BuildDir
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
}

# Build only the requested target
cmake --build $BuildDir --target $Target
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Find and run the executable from <year>/ so relative paths like "data/day1data.txt" work
$YearBuildDir = Join-Path $BuildDir $Year
$Exe = @(
    (Join-Path $YearBuildDir "$DayName.exe"),
    (Join-Path (Join-Path $YearBuildDir "Debug") "$DayName.exe"),
    (Join-Path (Join-Path $YearBuildDir "Release") "$DayName.exe"),
    (Join-Path $YearBuildDir $DayName),
    (Join-Path (Join-Path $YearBuildDir "Debug") $DayName),
    (Join-Path (Join-Path $YearBuildDir "Release") $DayName)
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $Exe) {
    Write-Error "Built executable for '$Target' not found in $YearBuildDir"
    exit 1
}

Push-Location $YearDir
try {
    & $Exe @ProgramArgs
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
