#!/usr/bin/env pwsh

[CmdletBinding()]

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [ValidateScript({
            if ([System.IO.Path]::GetExtension($_) -ieq ".lpz") {
                return $true
            }

            throw "The file must have a .lpz extension."
        })]
    [string] $FilePath
)

# Resolve to absolute path
try {
    $FilePath = (Resolve-Path -Path $FilePath -ErrorAction Stop).ProviderPath
}
catch {
    Write-Error "The file path '$FilePath' could not be resolved. $_"
    exit 1
}

# Verify the .lpz file exists
if (-not (Test-Path -Path $FilePath -PathType Leaf)) {
    Write-Error "The file '$FilePath' does not exist."
    exit 1
}

# Get folder and base name
$folder = Split-Path -Path $FilePath -Parent
$baseName = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)

# Look for the corresponding .sig file
$sigPath = Join-Path -Path $folder -ChildPath ($baseName + ".sig")
if (-not (Test-Path -Path $sigPath -PathType Leaf)) {
    Write-Error "The corresponding .sig file '$sigPath' does not exist."
    exit 1
}

# Use sigtozig.ps1 to create the .zig file from the .sig file
$sigtozig = Join-Path -Path $PSScriptRoot -ChildPath "sigtozig.ps1"
if (-not (Test-Path -Path $sigtozig -PathType Leaf)) {
    Write-Error "The sigtozig.ps1 script was not found at '$sigtozig'."
    exit 1
}

try {
    & $sigtozig $sigPath -Verbose:($VerbosePreference -eq 'Continue')

    if ($LASTEXITCODE -ne 0) {
        throw "sigtozig.ps1 exited with code $LASTEXITCODE"
    }
}
catch {
    Write-Error "Failed to create .zig file from $sigPath. $_"
    exit 1
}

# Use embedzig.ps1 to embed the .zig file into the .lpz archive
$embedzig = Join-Path -Path $PSScriptRoot -ChildPath "embedzig.ps1"
if (-not (Test-Path -Path $embedzig -PathType Leaf)) {
    Write-Error "The embedzig.ps1 script was not found at '$embedzig'."
    exit 1
}

try {
    $zigPath = Join-Path -Path $folder -ChildPath ($baseName + ".zig")
    & $embedzig $FilePath $zigPath -Verbose:($VerbosePreference -eq 'Continue')

    if ($LASTEXITCODE -ne 0) {
        throw "embedzig.ps1 exited with code $LASTEXITCODE"
    }
}
catch {
    Write-Error "Failed to embed $zigPath into $FilePath. $_"
    exit 1
}

exit 0
