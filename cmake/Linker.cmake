macro(GNURadioFramework_configure_linker project_name)
  set(GNURadioFramework_USER_LINKER_OPTION
    "DEFAULT"
      CACHE STRING "Linker to be used")
    set(GNURadioFramework_USER_LINKER_OPTION_VALUES "DEFAULT" "SYSTEM" "LLD" "GOLD" "BFD" "MOLD" "SOLD" "APPLE_CLASSIC" "MSVC")
  set_property(CACHE GNURadioFramework_USER_LINKER_OPTION PROPERTY STRINGS ${GNURadioFramework_USER_LINKER_OPTION_VALUES})
  list(
    FIND
    GNURadioFramework_USER_LINKER_OPTION_VALUES
    ${GNURadioFramework_USER_LINKER_OPTION}
    GNURadioFramework_USER_LINKER_OPTION_INDEX)

  if(${GNURadioFramework_USER_LINKER_OPTION_INDEX} EQUAL -1)
    message(
      STATUS
        "Using custom linker: '${GNURadioFramework_USER_LINKER_OPTION}', explicitly supported entries are ${GNURadioFramework_USER_LINKER_OPTION_VALUES}")
  endif()

  set_target_properties(${project_name} PROPERTIES LINKER_TYPE "${GNURadioFramework_USER_LINKER_OPTION}")
endmacro()
