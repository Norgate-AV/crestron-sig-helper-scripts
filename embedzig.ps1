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
    [string] $LpzPath,

    [Parameter(Mandatory = $true, Position = 1)]
    [ValidateNotNullOrEmpty()]
    [ValidateScript({
            if ([System.IO.Path]::GetExtension($_) -ieq ".zig") {
                return $true
            }

            throw "The file must have a .zig extension."
        })]
    [string] $ZigPath
)

function Get-ArchiveContents {
    param(
        [Parameter(Mandatory = $true)]
        [string] $ArchivePath
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    $entries = $zip.Entries | Select-Object -ExpandProperty FullName
    $zip.Dispose()

    return $entries
}

# Resolve to absolute paths
try {
    $LpzPath = (Resolve-Path -Path $LpzPath -ErrorAction Stop).ProviderPath
}
catch {
    Write-Error "The .lpz file path '$LpzPath' could not be resolved. $_"
    exit 1
}

try {
    $ZigPath = (Resolve-Path -Path $ZigPath -ErrorAction Stop).ProviderPath
}
catch {
    Write-Error "The .zig file path '$ZigPath' could not be resolved. $_"
    exit 1
}

# Verify both files exist
if (-not (Test-Path -Path $LpzPath -PathType Leaf)) {
    Write-Error "The .lpz file '$LpzPath' does not exist."
    exit 1
}

if (-not (Test-Path -Path $ZigPath -PathType Leaf)) {
    Write-Error "The .zig file '$ZigPath' does not exist."
    exit 1
}

# List the current contents of the .lpz archive before update
if ($VerbosePreference -eq 'Continue') {
    Write-Verbose "Contents of $([System.IO.Path]::GetFileName($LpzPath)) before update:"
    Get-ArchiveContents -ArchivePath $LpzPath | ForEach-Object { Write-Verbose "  $_" }
}

# Add the .zig file to the existing .lpz archive
try {
    Compress-Archive -Path $ZigPath -DestinationPath $LpzPath -Update | Out-Null
}
catch {
    Write-Error "Failed to add $ZigPath to $LpzPath. $_"
    exit 1
}

# List the contents of the .lpz archive after update
if ($VerbosePreference -eq 'Continue') {
    Write-Verbose "Contents of $([System.IO.Path]::GetFileName($LpzPath)) after update:"
    Get-ArchiveContents -ArchivePath $LpzPath | ForEach-Object { Write-Verbose "  $_" }
}

Write-Verbose "Successfully embedded $([System.IO.Path]::GetFileName($ZigPath)) into $([System.IO.Path]::GetFileName($LpzPath))"

exit 0
