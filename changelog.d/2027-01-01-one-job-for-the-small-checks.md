# Changed (2027-01-01, one job for the small checks)

- Python, PowerShell, the lockfile audit, the Renovate entry point and the submodule pins run in the lint job. Each had
  a runner of its own for a check of seconds. `powershell-quality.yml` keeps cargokit's one script and runs only when it changes. `security-audit.yml` keeps its weekly report.
- A pull request of the owner skips the x64 build when a signed local run proved the same files.
- Each change writes its changelog entry as a file in `changelog.d/`, so pull requests no longer conflict in this file.
