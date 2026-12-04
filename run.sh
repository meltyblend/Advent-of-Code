#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${ROOT}/build"

usage() {
    cat <<'EOF'
Usage:
  ./run.sh                    Run latest year, latest day
  ./run.sh <day>              Run latest year, specified day (e.g. 1, day1, day1.cpp)
  ./run.sh <year>             Run specified 4-digit year, latest day
  ./run.sh <year> <day>       Run specified year and day
  ./run.sh <day> -y <year>    Run specified day in given year (--year / -y)
  ./run.sh ... -- <args...>   Pass extra arguments to the compiled executable
EOF
}

YEAR=""
POSITIONAL=()
PROGRAM_ARGS=()
AFTER_DOUBLE_DASH=false

while [[ $# -gt 0 ]]; do
    if [[ "$AFTER_DOUBLE_DASH" == true ]]; then
        PROGRAM_ARGS+=("$1")
        shift
        continue
    fi

    case "$1" in
        --)
            AFTER_DOUBLE_DASH=true
            shift
            ;;
        -h|--help)
            if [[ ${#POSITIONAL[@]} -eq 0 && -z "$YEAR" ]]; then
                usage
                exit 0
            fi
            POSITIONAL+=("$1")
            shift
            ;;
        -y|--year|-Year)
            if [[ $# -lt 2 ]]; then
                echo "Error: $1 requires a 4-digit year argument." >&2
                exit 1
            fi
            YEAR="$2"
            shift 2
            ;;
        --year=*)
            YEAR="${1#--year=}"
            shift
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done

# Parse optional year + day arguments:
#   ./run.sh                 -> latest year, latest day
#   ./run.sh 1               -> latest year, day1
#   ./run.sh 2026            -> year 2026, latest day
#   ./run.sh 2026 1          -> year 2026, day1
#   ./run.sh 1 --year 2026   -> year 2026, day1
DAY=""
if [[ -z "$YEAR" && ${#POSITIONAL[@]} -ge 1 && "${POSITIONAL[0]}" =~ ^[0-9]{4}$ ]]; then
    YEAR="${POSITIONAL[0]}"
    if [[ ${#POSITIONAL[@]} -ge 2 ]]; then
        DAY="${POSITIONAL[1]}"
        if [[ ${#POSITIONAL[@]} -ge 3 ]]; then
            PROGRAM_ARGS=("${POSITIONAL[@]:2}" ${PROGRAM_ARGS[@]+"${PROGRAM_ARGS[@]}"})
        fi
    fi
elif [[ ${#POSITIONAL[@]} -ge 1 ]]; then
    DAY="${POSITIONAL[0]}"
    if [[ ${#POSITIONAL[@]} -ge 2 ]]; then
        PROGRAM_ARGS=("${POSITIONAL[@]:1}" ${PROGRAM_ARGS[@]+"${PROGRAM_ARGS[@]}"})
    fi
fi

# Pick the latest 4-digit year folder if no year was specified
if [[ -z "$YEAR" ]]; then
    latest_year=-1
    for dir in "$ROOT"/*/; do
        [[ -d "$dir" ]] || continue
        name="$(basename "$dir")"
        if [[ "$name" =~ ^[0-9]{4}$ ]]; then
            num=$((10#$name))
            if (( num > latest_year )); then
                latest_year=$num
                YEAR="$name"
            fi
        fi
    done

    if [[ -z "$YEAR" ]]; then
        echo "Error: No year folders (e.g. 2026) found in $ROOT" >&2
        exit 1
    fi
fi

YEAR_DIR="${ROOT}/${YEAR}"
DAYS_DIR="${YEAR_DIR}/days"
if [[ ! -d "$DAYS_DIR" ]]; then
    echo "Error: Days directory not found: $DAYS_DIR" >&2
    exit 1
fi

# Determine which day to build
if [[ -z "$DAY" ]]; then
    latest_day=-1
    DAY_NAME=""
    for src in "$DAYS_DIR"/day*.cpp; do
        [[ -f "$src" ]] || continue
        base="$(basename "$src" .cpp)"
        if [[ "$base" =~ ^day(0?[1-9]|[12][0-9]|3[01])$ ]]; then
            num_str="${base#day}"
            num=$((10#$num_str))
            if (( num > latest_day )); then
                latest_day=$num
                DAY_NAME="$base"
            fi
        fi
    done

    if [[ -z "$DAY_NAME" ]]; then
        echo "Error: No day<n>.cpp files found in $DAYS_DIR" >&2
        exit 1
    fi
else
    clean="${DAY%.cpp}"
    if [[ "$clean" == day* ]]; then
        DAY_NAME="$clean"
    else
        DAY_NAME="day${clean}"
    fi
fi

SOURCE_FILE="${DAYS_DIR}/${DAY_NAME}.cpp"
if [[ ! -f "$SOURCE_FILE" ]]; then
    echo "Error: Source file not found: $SOURCE_FILE" >&2
    exit 1
fi

TARGET="${YEAR}_${DAY_NAME}"

if ! command -v cmake >/dev/null 2>&1; then
    if [[ "$(uname -s)" == "Darwin" ]]; then
        echo "Error: cmake not found on PATH. Install with: brew install cmake ninja" >&2
    else
        echo "Error: cmake not found on PATH. Please install cmake." >&2
    fi
    exit 1
fi

if [[ "$(uname -s)" == "Darwin" ]] && ! xcode-select -p >/dev/null 2>&1; then
    echo "Error: Xcode Command Line Tools not found. Install with: xcode-select --install" >&2
    exit 1
fi

# Configure CMake on first run, or reconfigure if this target is brand new
CACHE_FILE="${BUILD_DIR}/CMakeCache.txt"
if [[ ! -f "$CACHE_FILE" ]]; then
    GEN_ARGS=()
    if command -v ninja >/dev/null 2>&1; then
        GEN_ARGS=(-G Ninja)
    fi
    cmake -S "$ROOT" -B "$BUILD_DIR" ${GEN_ARGS[@]+"${GEN_ARGS[@]}"}
else
    NEEDS_RECONFIGURE=false
    if [[ -f "${BUILD_DIR}/build.ninja" ]]; then
        if ! grep -Eq "^[[:space:]]*build[[:space:]]+${TARGET}(\.exe)?:" "${BUILD_DIR}/build.ninja"; then
            NEEDS_RECONFIGURE=true
        fi
    elif [[ -f "${BUILD_DIR}/Makefile" ]]; then
        if [[ ! -d "${BUILD_DIR}/CMakeFiles/${TARGET}.dir" ]]; then
            NEEDS_RECONFIGURE=true
        fi
    else
        FOUND_XCODE_TARGET=false
        for pbx in "${BUILD_DIR}"/*.xcodeproj/project.pbxproj; do
            if [[ -f "$pbx" ]] && grep -Fq "$TARGET" "$pbx"; then
                FOUND_XCODE_TARGET=true
                break
            fi
        done
        if [[ "$FOUND_XCODE_TARGET" == false ]]; then
            NEEDS_RECONFIGURE=true
        fi
    fi

    if [[ "$NEEDS_RECONFIGURE" == true ]]; then
        cmake -S "$ROOT" -B "$BUILD_DIR"
    fi
fi

# Build only the requested target
cmake --build "$BUILD_DIR" --target "$TARGET"

# Find and run the executable from <year>/ so relative paths like "data/day1data.txt" work
EXE=""
for candidate in \
    "${BUILD_DIR}/${YEAR}/${DAY_NAME}" \
    "${BUILD_DIR}/${YEAR}/Debug/${DAY_NAME}" \
    "${BUILD_DIR}/${YEAR}/Release/${DAY_NAME}" \
    "${BUILD_DIR}/${YEAR}/${DAY_NAME}.exe"
do
    if [[ -x "$candidate" && ! -d "$candidate" ]]; then
        EXE="$candidate"
        break
    fi
done

if [[ -z "$EXE" ]]; then
    echo "Error: Built executable for '${TARGET}' not found in ${BUILD_DIR}/${YEAR}" >&2
    exit 1
fi

cd "$YEAR_DIR"
exec "$EXE" ${PROGRAM_ARGS[@]+"${PROGRAM_ARGS[@]}"}
