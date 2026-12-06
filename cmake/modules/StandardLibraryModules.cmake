# Where libc++ keeps the module sources its manifest names.
#
# CMake 4.5 reads libc++.modules.json while it detects the compiler. On Ubuntu
# 26.04 two copies of that file exist - the one clang reports and the one in the
# LLVM tree it is symlinked into - and the sources are named relative to the
# second. A build left with the first looks for them in a directory that does
# not exist, and every target asking for a standard fails to generate. The copy
# beside the compiler is the one whose names resolve, here and in every other
# environment measured.
#
# The clang-libc++ preset names this file in CMAKE_PROJECT_TOP_LEVEL_INCLUDES,
# which project() includes before it enables a language: the variable set below
# is read while the compiler is detected, so a set() after project() arrives too
# late.
#
# Two things have to hold, and either alone is not enough. Being named here says
# a build means to be on libc++; carrying -stdlib=libc++ says it is. A preset
# inheriting from the libc++ one and replacing the flags would otherwise hand a
# libc++ manifest to a build on libstdc++, which configures and then answers
# every feature check with "absent" - worse than the failure this prevents.
#
# docs/standard-library.md has the measurements.

# Loud where a name this close to StandardLibraryFeatures.cmake invites an
# include() after project(): there the variable would be set too late to be
# read, and this file would report success.
if(CMAKE_CXX_COMPILER_LOADED)
    message(FATAL_ERROR
        "StandardLibraryModules.cmake runs before a language is enabled;"
        " name it in CMAKE_PROJECT_TOP_LEVEL_INCLUDES")
endif()

# A CMake that does not read the variable needs nothing of this.
if(CMAKE_VERSION VERSION_LESS 4.5)
    return()
endif()

# A value of any kind, an empty one included, is somebody answering this for
# themselves.
if(DEFINED CMAKE_CXX_STDLIB_MODULES_JSON OR NOT CMAKE_CXX_COMPILER)
    return()
endif()

if(NOT CMAKE_CXX_FLAGS MATCHES "-stdlib=libc\\+\\+")
    return()
endif()

block(SCOPE_FOR VARIABLES PROPAGATE CMAKE_CXX_STDLIB_MODULES_JSON)
    # -print-resource-dir is clang's, and gcc refuses it.
    execute_process(
        COMMAND "${CMAKE_CXX_COMPILER}" -print-resource-dir
        OUTPUT_VARIABLE resource
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET
        RESULT_VARIABLE asked)

    if(NOT asked EQUAL 0)
        message(STATUS "libc++ module manifest: the compiler reports no resource directory")
    else()
        cmake_path(GET resource PARENT_PATH clangdir)
        cmake_path(GET clangdir PARENT_PATH libdir)
        set(manifest "${libdir}/libc++.modules.json")

        # Absent is not a case to repair: a libc++ without a manifest needs
        # none, and one that keeps it elsewhere is CMake's own file to find.
        # Said out loud, because the generate error it can end in names no
        # manifest.
        if(EXISTS "${manifest}")
            set(CMAKE_CXX_STDLIB_MODULES_JSON "${manifest}")
            message(STATUS "libc++ module manifest: ${manifest}")
        else()
            message(STATUS "libc++ module manifest: none at ${manifest}, so CMake chooses")
        endif()
    endif()
endblock()
