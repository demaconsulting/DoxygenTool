# Instructions for AI Agents

This document provides guidance for AI agents contributing to the DoxygenTool project.

## Project Overview

DoxygenTool is a .NET tool wrapper for the Doxygen documentation generator. The project repackages Doxygen binaries for
multiple platforms as a .NET global/local tool, allowing version control through .NET tool manifests.

## Important Guidelines

### README.md Special Requirements

**CRITICAL**: The README.md file is distributed in the NuGet package and must only contain absolute URLs. This is
because:

- The README.md is included in the NuGet package
- Relative links will not work when viewed from NuGet.org
- Relative links will not work when the package is installed locally

When editing README.md:

- Use only absolute URLs (e.g., `https://github.com/demaconsulting/DoxygenTool/blob/main/...`)
- Do not use relative paths (e.g., `./file.md` or `../file.md`)
- Use Markdown link reference format for better maintainability
- All links should point to stable references (main branch or specific tags)
- The README must link the upstream [Doxygen repository](https://github.com/doxygen/doxygen), which is the reference
  for the source code of the packaged binaries

### License Policy

- The package license (the nuspec `<license>` and the README) is the license of the bundled tool: Doxygen's
  GPL-2.0-only. It is not a union of the licenses of everything Doxygen links or vendors.
- The SBOM records every bundled component with its own license, including exceptions (for example
  `Apache-2.0 WITH LLVM-exception`).
- DEMA Consulting redistributes the unmodified upstream release and makes no source offer of its own: the upstream
  repository linked from the README is the reference for the source.
- Trust what upstream states, and record what it does not state as a gap (`dependencies-complete: false`, or a
  recorded waiver with its reason). Do not deduce or reconstruct information that upstream does not provide.

### Quality Standards

All contributions must pass quality checks, run by the DEMA .NET tools in `.config/dotnet-tools.json`:

1. **YAML**: YamlLint (`dotnet yamllint`), configured by `.yamllint.yaml`
2. **Spelling**: TextLint (`dotnet textlint`), configured by `.textlint.yaml`
3. **Markdown**: LintMark (`dotnet lintmark`), configured by `.lintmark.yaml`

Run them through the scripts, which require a scope (see `pwsh ./<script> -Help`):

- `pwsh ./fix.ps1 -Changed` applies the auto-fixers (YAML and Markdown formatting) and always exits 0
- `pwsh ./lint.ps1 -Changed` runs the checks whose inputs changed while iterating
- `pwsh ./lint.ps1 -All` runs every check once before the pull request

`lint.ps1 -All` is the merge gate run by the Quality Checks job in `.github/workflows/build_on_push.yaml`.
`scripts/ProjectScripts.psm1` holds the scoping logic the scripts share; it is copied verbatim from the Agents
repository, so never edit it here. There is no `build.ps1`: packaging runs only in CI (see Build Process).

### Testing Changes

When making changes:

1. Run `pwsh ./fix.ps1 -Changed`, then follow the YAML, spelling, and Markdown rules
2. Test changes locally before committing
3. Verify quality checks pass as part of testing
4. For build-related changes, test the full build process
5. For documentation changes, verify all links are absolute URLs (especially in README.md)

### CI Testing

The project uses automated CI testing in `.github/workflows/build.yaml`:

1. **Probe Job**: Runs `doxygen -V` of the upstream archive natively on windows-latest and ubuntu-latest, and
   captures the commit and the versions of clang and sqlite3 with VersionMark (`.versionmark.yaml`)
2. **Build Job**: Builds the NuGet package, with its embedded SBOM, on ubuntu-latest
3. **Test Job**: Matrix tests the built package across:
   - Operating Systems: ubuntu-latest, windows-latest
   - .NET Versions: 8.x, 9.x, 10.x

The test job verifies that the packaged Doxygen tool can be installed and executed correctly by:

- Installing the tool as a local .NET tool
- Running `doxygen --help` to verify basic functionality
- Running `doxygen --version` to verify version information

## Build Process

The project uses a multi-stage build process:

1. Probes the Doxygen binaries for the facts that only running them can tell (the probe job)
2. Downloads the DotnetToolWrapper binaries and their SBOM (`DotnetToolWrapper.spdx.json`)
3. Downloads the Doxygen binaries for Windows and Linux, and reads the versions of the code that Doxygen vendors
   from its source archive (`pack/Get-DoxygenFacts.ps1`)
4. Creates the NuGet package; SbomMark embeds its CycloneDX and SPDX SBOMs from `pack/doxygen.decoration.yaml`,
   the captures, and the wrapper SBOM
5. Verifies the SBOMs (`sbommark verify`, `sbommark check --profile ntia-2021`) and extracts them for the release

The SBOM facts are never typed per release: when a Doxygen update changes the layout of its archives or of `deps/`,
the harvest or the checks of the build fail, and the decoration or `pack/Get-DoxygenFacts.ps1` needs updating.

## File Structure

- `.github/` - CI/CD workflows, issue templates, and dependabot config
- `pack/` - NuGet package source and build files, including the SBOM decoration (`doxygen.decoration.yaml`) and
  the harvest of the vendored versions (`Get-DoxygenFacts.ps1`)
- `.versionmark.yaml` - The `doxygen -V` facts and build tools that VersionMark captures for the SBOM
- `scripts/ProjectScripts.psm1` - Shared scoping logic for the scripts (never edit it here)
- `lint.ps1` - Lint checks (`-All` is the CI merge gate)
- `fix.ps1` - Auto-fixers for YAML and Markdown formatting
- `.textlint.yaml` - Spelling dictionary and configuration (TextLint)
- `.lintmark.yaml` - Markdown linting rules (LintMark)
- `.yamllint.yaml` - YAML linting rules (YamlLint)
- `README.md` - Project documentation (must use absolute URLs only)
- `CONTRIBUTING.md` - Contribution guidelines
- `SECURITY.md` - Security policy
- `CODE_OF_CONDUCT.md` - Community code of conduct

## Common Tasks

### Adding Dependencies

Dependencies are managed through:

- `.github/dependabot.yml` - Automated dependency updates
- `.config/dotnet-tools.json` - .NET tool dependencies

### Updating Documentation

1. Edit the relevant Markdown file
2. Ensure README.md uses absolute URLs only
3. Run `pwsh ./fix.ps1 -Changed` and `pwsh ./lint.ps1 -Changed`
4. Verify all links work correctly

### Modifying Build Process

1. Edit the appropriate workflow file in `.github/workflows/`
2. Test changes in a feature branch
3. Monitor the CI/CD pipeline for issues

## References

- [Doxygen Official Site][doxygen]
- [.NET Tools Documentation][dotnet-tools]
- [NuGet Package Documentation][nuget]

[doxygen]: https://www.doxygen.nl/
[dotnet-tools]: https://learn.microsoft.com/en-us/dotnet/core/tools/global-tools
[nuget]: https://learn.microsoft.com/en-us/nuget/
