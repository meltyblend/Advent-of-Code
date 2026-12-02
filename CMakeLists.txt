cmake_minimum_required(VERSION 3.16)
project(AdventOfCode LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Automatically discover <year>/days/day1.cpp through day31.cpp (e.g. 2026/days/day1.cpp)
file(GLOB DAY_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/*/days/day*.cpp")

foreach(SRC IN LISTS DAY_SOURCES)
    get_filename_component(DAY_NAME "${SRC}" NAME_WE)
    get_filename_component(DAYS_DIR "${SRC}" DIRECTORY)
    get_filename_component(YEAR_DIR "${DAYS_DIR}" DIRECTORY)
    get_filename_component(YEAR "${YEAR_DIR}" NAME)

    if(YEAR MATCHES "^[0-9][0-9][0-9][0-9]$" AND DAY_NAME MATCHES "^day(0?[1-9]|[12][0-9]|3[01])$")
        set(TARGET_NAME "${YEAR}_${DAY_NAME}")
        add_executable(${TARGET_NAME} "${SRC}")
        set_target_properties(${TARGET_NAME} PROPERTIES
            OUTPUT_NAME "${DAY_NAME}"
            RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/${YEAR}"
        )
        if(MSVC)
            target_compile_options(${TARGET_NAME} PRIVATE /W4)
        else()
            target_compile_options(${TARGET_NAME} PRIVATE -Wall -Wextra)
        endif()
    endif()
endforeach()
