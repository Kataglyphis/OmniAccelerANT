include("${CMAKE_CURRENT_LIST_DIR}/oxidant-ort-devices.cmake")

# The provider this build is for; AMD's only where OxidANT says that it can.
function(omni_linux_ort_device output oxidant_dir)
  set(_provider "$ENV{KATAGLYPHIS_ORT_PROVIDER}")
  if(_provider STREQUAL "")
    set(_provider "cpu")
  endif()
  if(NOT
     _provider
     MATCHES
     "^(cpu|cuda|migraphx)$")
    message(FATAL_ERROR "KATAGLYPHIS_ORT_PROVIDER must be cpu, cuda, or migraphx")
  endif()
  string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" _arch)
  if(_provider STREQUAL "migraphx")
    if(NOT
       _arch
       MATCHES
       "^(x86_64|amd64)$")
      message(FATAL_ERROR "Linux AMD GPU builds are supported on x64 only")
    endif()
    omni_oxidant_advertises_ort_device(_supports_migraphx "${oxidant_dir}" "migraphx")
    if(NOT _supports_migraphx)
      message(FATAL_ERROR "MIGraphX builds require an OxidANT pin advertising AMD provider selection")
    endif()
  endif()
  set(${output}
      "${_provider}"
      PARENT_SCOPE)
endfunction()

# The GPU modules a package of this provider carries beside ONNX Runtime; the hub names AMD's plugin module and its place in the image.
function(
  omni_linux_ort_modules
  output
  provider
  ort_lib_dir
  hub_dir)
  set(_modules "")
  if(provider STREQUAL "cuda")
    set(_modules "${ort_lib_dir}/libonnxruntime_providers_shared.so" "${ort_lib_dir}/libonnxruntime_providers_cuda.so")
  elseif(provider STREQUAL "migraphx")
    execute_process(
      COMMAND bash -c [=[set -e; source "$1"; printf '%s/%s' "$(ort_amdgpu_ep_dir)" "${ORT_AMDGPU_EP_MODULE:?}"]=] _
              "${hub_dir}/linux/scripts/06-packaging/ort-runtime-bundle.sh"
      RESULT_VARIABLE _status
      OUTPUT_VARIABLE _modules)
    if(NOT
       _status
       STREQUAL
       "0"
       OR _modules STREQUAL "")
      message(
        FATAL_ERROR
          "MIGraphX builds need the plugin module's name and place from ANTfrastructure's ort-runtime-bundle.sh under ${hub_dir}"
      )
    endif()
  endif()
  set(${output}
      "${_modules}"
      PARENT_SCOPE)
endfunction()
