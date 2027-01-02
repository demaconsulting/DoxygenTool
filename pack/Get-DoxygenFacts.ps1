<#
.SYNOPSIS
    Reads the versions of the code that a Doxygen release vendors, for the SBOM.

.DESCRIPTION
    Writes a flat JSON object of SbomMark decoration variables (pack/doxygen.decoration.yaml): the versions of the
    code under deps/ of the Doxygen source archive, which Doxygen builds into its binaries. Every version is required:
    a file that no longer has the expected form fails the script, so a Doxygen update that moves or changes vendored
    code is noticed instead of producing a stale SBOM.

.PARAMETER SourceFolder
    The extracted doxygen-<version>.src.tar.gz (the folder that holds deps/). The source archive leaves out
    deps/iconv_winbuild/include/iconv.h, so the build adds it from the release tag.

.PARAMETER Output
    The JSON file to write.
#>
param(
    [Parameter(Mandatory)] [string] $SourceFolder,
    [Parameter(Mandatory)] [string] $Output
)

$ErrorActionPreference = 'Stop'

# The groups of the first line of a file that matches a pattern
function Get-Match([string] $Path, [string] $Pattern) {
    $match = Select-String -LiteralPath (Join-Path $SourceFolder $Path) -Pattern $Pattern | Select-Object -First 1
    if (-not $match) { throw "Pattern '$Pattern' not found in $Path" }
    return $match.Matches[0].Groups
}

# A version that a header encodes as one number: major * 10000 + minor * 100 + patch
function ConvertFrom-PackedVersion([string] $Value) {
    $n = [int]$Value
    return '{0}.{1}.{2}' -f [math]::Floor($n / 10000), ([math]::Floor($n / 100) % 100), ($n % 100)
}

# A version that a header defines as <prefix>_MAJOR, <prefix>_MINOR and <prefix>_PATCH
function Get-MacroVersion([string] $Path, [string] $Prefix) {
    return (('MAJOR', 'MINOR', 'PATCH') | ForEach-Object { (Get-Match $Path "define ${Prefix}_$_\s+(\d+)")[1].Value }) -join '.'
}

# libiconv defines its version as (major << 8) + minor
$iconv = [Convert]::ToInt32((Get-Match 'deps/iconv_winbuild/include/iconv.h' 'define _LIBICONV_VERSION 0x([0-9a-fA-F]+)')[1].Value, 16)

$facts = [ordered]@{
    'fmt-version'            = ConvertFrom-PackedVersion (Get-Match 'deps/fmt/include/fmt/base.h' 'define FMT_VERSION (\d+)')[1].Value
    'spdlog-version'         = Get-MacroVersion 'deps/spdlog/include/spdlog/version.h' 'SPDLOG_VER'
    'nlohmann-json-version'  = Get-MacroVersion 'deps/nlohmann/json.hpp' 'NLOHMANN_JSON_VERSION'
    'ghc-filesystem-version' = ConvertFrom-PackedVersion (Get-Match 'deps/filesystem/filesystem.hpp' 'define GHC_FILESYSTEM_VERSION (\d+)L')[1].Value
    'sqlite3-version'        = (Get-Match 'deps/sqlite3/sqlite3.h' 'define SQLITE_VERSION\s+"([^"]+)"')[1].Value
    'cpp-base64-version'     = (Get-Match 'deps/cpp-base64/base64.h' 'Version: (\S+)')[1].Value
    'lodepng-version'        = (Get-Match 'deps/liblodepng/lodepng.h' 'LodePNG version (\d+)')[1].Value
    'svgjs-version'          = (Get-Match 'deps/svg/README' 'svgdotjs\s+(\S+):')[1].Value
    'svgpan-version'         = (Get-Match 'deps/svg/README' 'svgpan-\S+\s+(\S+):')[1].Value
    'libiconv-version'       = '{0}.{1}' -f ($iconv -shr 8), ($iconv -band 0xFF)
}

$facts | ConvertTo-Json | Set-Content -LiteralPath $Output -Encoding utf8NoBOM
$facts | Format-Table -AutoSize | Out-String | Write-Host
