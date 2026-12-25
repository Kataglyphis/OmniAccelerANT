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

# The GPU modules a package of this provider carries beside ONNX Runtime; AMD's needs the hub's ChainOnnxRuntime.cmake.
function(
  omni_linux_ort_modules
  output
  provider
  ort_lib_dir)
  set(_modules "")
  if(provider STREQUAL "cuda")
    set(_modules "${ort_lib_dir}/libonnxruntime_providers_shared.so" "${ort_lib_dir}/libonnxruntime_providers_cuda.so")
  elseif(provider STREQUAL "migraphx")
    kataglyphis_amdgpu_ep_module(_modules)
  endif()
  set(${output}
      "${_modules}"
      PARENT_SCOPE)
endfunction()
