#!/usr/bin/env pwsh

[CmdletBinding()]

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [ValidateScript({
            if ([System.IO.Path]::GetExtension($_) -ieq ".sig") {
                return $true
            }

            throw "The file must have a .sig extension."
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

# Verify the file exists
if (-not (Test-Path -Path $FilePath -PathType Leaf)) {
    Write-Error "The file '$FilePath' does not exist."
    exit 1
}

# Get folder and base name
$folder = Split-Path -Path $FilePath -Parent
$baseName = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)

# Output file path
$zigPath = Join-Path -Path $folder -ChildPath ($baseName + ".zig")

# Compress the file into .zig (zip format)
try {
    Compress-Archive -Path $FilePath -DestinationPath $zigPath -Force | Out-Null
}
catch {
    Write-Error "Failed to compress $FilePath to $zigPath. $_"
    exit 1
}

Write-Verbose "Successfully compressed $([System.IO.Path]::GetFileName($FilePath)) to $([System.IO.Path]::GetFileName($zigPath))"

exit 0
