# Advent-of-Code
my adventofcode.com solutions in C++

## Building & Running

Requires CMake 3.16+ and a C++20 compiler (Apple Clang via Xcode Command Line Tools on macOS, or MSVC/MinGW on Windows). Ninja is optional and used automatically when installed.

### macOS / Linux

```bash
./run.sh                 # latest year, latest day
./run.sh 1               # latest year, day1
./run.sh 2026            # year 2026, latest day
./run.sh 2026 1          # year 2026, day1
./run.sh 1 --year 2026   # year 2026, day1
```

### Windows (PowerShell)

```powershell
.\run                    # latest year, latest day
.\run 1                  # latest year, day1
.\run 2026               # year 2026, latest day
.\run 2026 1             # year 2026, day1
.\run 1 -Year 2026       # year 2026, day1
```

### Direct CMake

```bash
cmake -S . -B build -G Ninja
cmake --build build --target 2026_day1
(cd 2026 && ../build/2026/day1)
```
