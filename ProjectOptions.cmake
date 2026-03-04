include(cmake/SystemLink.cmake)
include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(GNURadioFramework_supports_sanitizers)
  # Emscripten doesn't support sanitizers
  if(EMSCRIPTEN)
    set(SUPPORTS_UBSAN OFF)
    set(SUPPORTS_ASAN OFF)
  elseif((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(GNURadioFramework_setup_options)
  option(GNURadioFramework_ENABLE_HARDENING "Enable hardening" ON)
  option(GNURadioFramework_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    GNURadioFramework_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    GNURadioFramework_ENABLE_HARDENING
    OFF)

  GNURadioFramework_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR GNURadioFramework_PACKAGING_MAINTAINER_MODE)
    option(GNURadioFramework_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(GNURadioFramework_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(GNURadioFramework_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(GNURadioFramework_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(GNURadioFramework_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(GNURadioFramework_ENABLE_PCH "Enable precompiled headers" OFF)
    option(GNURadioFramework_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(GNURadioFramework_ENABLE_IPO "Enable IPO/LTO" ON)
    option(GNURadioFramework_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(GNURadioFramework_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(GNURadioFramework_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(GNURadioFramework_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(GNURadioFramework_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(GNURadioFramework_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(GNURadioFramework_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(GNURadioFramework_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(GNURadioFramework_ENABLE_PCH "Enable precompiled headers" OFF)
    option(GNURadioFramework_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      GNURadioFramework_ENABLE_IPO
      GNURadioFramework_WARNINGS_AS_ERRORS
      GNURadioFramework_ENABLE_SANITIZER_ADDRESS
      GNURadioFramework_ENABLE_SANITIZER_LEAK
      GNURadioFramework_ENABLE_SANITIZER_UNDEFINED
      GNURadioFramework_ENABLE_SANITIZER_THREAD
      GNURadioFramework_ENABLE_SANITIZER_MEMORY
      GNURadioFramework_ENABLE_UNITY_BUILD
      GNURadioFramework_ENABLE_CLANG_TIDY
      GNURadioFramework_ENABLE_CPPCHECK
      GNURadioFramework_ENABLE_COVERAGE
      GNURadioFramework_ENABLE_PCH
      GNURadioFramework_ENABLE_CACHE)
  endif()

  GNURadioFramework_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (GNURadioFramework_ENABLE_SANITIZER_ADDRESS OR GNURadioFramework_ENABLE_SANITIZER_THREAD OR GNURadioFramework_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(GNURadioFramework_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(GNURadioFramework_global_options)
  if(GNURadioFramework_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    GNURadioFramework_enable_ipo()
  endif()

  GNURadioFramework_supports_sanitizers()

  if(GNURadioFramework_ENABLE_HARDENING AND GNURadioFramework_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR GNURadioFramework_ENABLE_SANITIZER_UNDEFINED
       OR GNURadioFramework_ENABLE_SANITIZER_ADDRESS
       OR GNURadioFramework_ENABLE_SANITIZER_THREAD
       OR GNURadioFramework_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${GNURadioFramework_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${GNURadioFramework_ENABLE_SANITIZER_UNDEFINED}")
    GNURadioFramework_enable_hardening(GNURadioFramework_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(GNURadioFramework_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(GNURadioFramework_warnings INTERFACE)
  add_library(GNURadioFramework_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  GNURadioFramework_set_project_warnings(
    GNURadioFramework_warnings
    ${GNURadioFramework_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  include(cmake/Linker.cmake)
  # Must configure each target with linker options, we're avoiding setting it globally for now

  if(NOT EMSCRIPTEN)
    include(cmake/Sanitizers.cmake)
    GNURadioFramework_enable_sanitizers(
      GNURadioFramework_options
      ${GNURadioFramework_ENABLE_SANITIZER_ADDRESS}
      ${GNURadioFramework_ENABLE_SANITIZER_LEAK}
      ${GNURadioFramework_ENABLE_SANITIZER_UNDEFINED}
      ${GNURadioFramework_ENABLE_SANITIZER_THREAD}
      ${GNURadioFramework_ENABLE_SANITIZER_MEMORY})
  endif()

  set_target_properties(GNURadioFramework_options PROPERTIES UNITY_BUILD ${GNURadioFramework_ENABLE_UNITY_BUILD})

  if(GNURadioFramework_ENABLE_PCH)
    target_precompile_headers(
      GNURadioFramework_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(GNURadioFramework_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    GNURadioFramework_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(GNURadioFramework_ENABLE_CLANG_TIDY)
    GNURadioFramework_enable_clang_tidy(GNURadioFramework_options ${GNURadioFramework_WARNINGS_AS_ERRORS})
  endif()

  if(GNURadioFramework_ENABLE_CPPCHECK)
    GNURadioFramework_enable_cppcheck(${GNURadioFramework_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(GNURadioFramework_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    GNURadioFramework_enable_coverage(GNURadioFramework_options)
  endif()

  if(GNURadioFramework_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(GNURadioFramework_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(GNURadioFramework_ENABLE_HARDENING AND NOT GNURadioFramework_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR GNURadioFramework_ENABLE_SANITIZER_UNDEFINED
       OR GNURadioFramework_ENABLE_SANITIZER_ADDRESS
       OR GNURadioFramework_ENABLE_SANITIZER_THREAD
       OR GNURadioFramework_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    GNURadioFramework_enable_hardening(GNURadioFramework_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
