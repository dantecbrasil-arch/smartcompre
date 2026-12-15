# Run from any directory. Use -SdkRoot only with a prepared Flutter SDK.
[CmdletBinding()]
param([string]$SdkRoot)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
foreach ($required in 'pubspec.yaml', '.dart_tool/package_config.json', 'lib', 'test') {
    if (-not (Test-Path -LiteralPath (Join-Path $root $required))) {
        throw "Missing $required in the Flutter project."
    }
}

# Flutter 3.44.8 counts characters instead of UTF-8 bytes in the LSP header.
# Replace only non-ASCII path components with their Windows short names.
$target = $root
if ($env:OS -eq 'Windows_NT' -and $root -match '[^\x00-\x7f]') {
    $fs = New-Object -ComObject Scripting.FileSystemObject
    $dir = Get-Item -LiteralPath $root
    $parts = @()
    while ($null -ne $dir.Parent) {
        $name = $dir.Name
        if ($name -match '[^\x00-\x7f]') {
            $aliasName = $fs.GetFolder($dir.FullName).ShortName
            if ($aliasName -and $aliasName -notmatch '[^\x00-\x7f]') {
                $name = $aliasName
            } else {
                Write-Warning 'No ASCII short name available. Trying the original path.'
            }
        }
        $parts = @($name) + $parts
        $dir = $dir.Parent
    }
    $target = Join-Path $dir.FullName ($parts -join '\')
    if ((Get-Item -LiteralPath $target).FullName -ne (Get-Item -LiteralPath $root).FullName) {
        throw 'The resolved folder does not match the project.'
    }
}

Push-Location -LiteralPath $root
try {
    $options = @('analyze', '--no-pub', '--fatal-infos', '--fatal-warnings', $target)
    if ($SdkRoot) {
        $sdk = (Resolve-Path -LiteralPath $SdkRoot).Path
        $dart = Join-Path $sdk 'bin/cache/dart-sdk/bin/dart.exe'
        $tools = Join-Path $sdk 'bin/cache/flutter_tools.snapshot'
        if (!(Test-Path -LiteralPath $dart) -or !(Test-Path -LiteralPath $tools)) {
            throw 'Prepared Flutter SDK is incomplete.'
        }
        $previousRoot = $env:FLUTTER_ROOT
        $previousAppData = $env:APPDATA
        $previousLocalData = $env:LOCALAPPDATA
        try {
            $env:FLUTTER_ROOT = $sdk
            # Isolate analysis server caches in the writable SDK copy.
            $env:APPDATA = $sdk
            $env:LOCALAPPDATA = $sdk
            & $dart $tools --suppress-analytics @options
            $status = $LASTEXITCODE
        } finally {
            $env:FLUTTER_ROOT = $previousRoot
            $env:APPDATA = $previousAppData
            $env:LOCALAPPDATA = $previousLocalData
        }
    } else {
        & flutter @options
        $status = $LASTEXITCODE
    }
} finally {
    Pop-Location
}
exit $status
