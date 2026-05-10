# Copyright (c) 2024-present The Zork Network developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or https://opensource.org/license/mit.

# Generate C headers from binary files (mirrors %.json.h / %.raw.h rules in Makefile.test.include).
function(zorkcoin_hexdump_header out_var input_file namespace_prefix)
  get_filename_component(base "${input_file}" NAME_WE)
  get_filename_component(out_dir "${input_file}" DIRECTORY)
  set(out_h "${CMAKE_CURRENT_BINARY_DIR}/${out_dir}/${base}.json.h")
  if("${input_file}" MATCHES "\\.raw$")
    set(out_h "${CMAKE_CURRENT_BINARY_DIR}/${out_dir}/${base}.raw.h")
  endif()
  add_custom_command(
    OUTPUT "${out_h}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/${out_dir}"
    COMMAND bash -c
      "echo '${namespace_prefix}' > '${out_h}.new' && "
      "hexdump -v -e '8/1 \"0x%02x, \"' -e '\"\\n\"' '${input_file}' | sed -e 's/0x  ,//g' >> '${out_h}.new' && "
      "echo '};};' >> '${out_h}.new' && mv -f '${out_h}.new' '${out_h}'"
    DEPENDS "${input_file}"
    VERBATIM
  )
  set(${out_var} "${out_h}" PARENT_SCOPE)
endfunction()
