# Fixed (2027-01-01, the GPU packages build again)

- The GPU packages' first check looked for OxidANT's plugin table in its old folder, so no GPU package was built. It now
  reads `crates/ort`. Every script suite run repeats the check on the pinned submodules, so the next move fails at once.
