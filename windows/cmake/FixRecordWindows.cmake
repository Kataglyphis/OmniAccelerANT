# record_windows 2.4.0 needs an implicit EncodableMap conversion that Flutter's header declares explicit; clang-cl refuses it.
set(_record_file "audio_device/record_audio_device.cpp")
get_target_property(_record_dir record_windows_plugin SOURCE_DIR)
file(READ "${_record_dir}/${_record_file}" _record_text)
string(
  REPLACE "devices.push_back(flutter::EncodableMap("
          "devices.emplace_back(flutter::EncodableMap("
          _record_fixed
          "${_record_text}")

# Unchanged text means a release fixed it: delete this file then.
if(_record_fixed STREQUAL _record_text)
  message(WARNING "record_windows no longer needs windows/cmake/FixRecordWindows.cmake; delete it")
else()
  # A copy in the build tree: the plugin's own directory is a link into pub's shared cache.
  set(_record_copy "${CMAKE_BINARY_DIR}/fixed_plugins/record_windows/${_record_file}")
  file(
    CONFIGURE
    OUTPUT
    "${_record_copy}"
    CONTENT
    "@_record_fixed@"
    @ONLY)
  get_target_property(_record_sources record_windows_plugin SOURCES)
  list(TRANSFORM _record_sources REPLACE "^(.*/)?${_record_file}$" "${_record_copy}")
  set_target_properties(record_windows_plugin PROPERTIES SOURCES "${_record_sources}")
endif()
