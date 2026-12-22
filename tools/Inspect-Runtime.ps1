#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Adapted from USBDM-Pi tools/Inspect-Runtime.ps1 at 2d0e70c.
# Inventory local vendor files only. Never execute/load them or install drivers.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$SourceDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../src/Hcs08.Core.psm1') -Force
$root = (Resolve-Path -LiteralPath $SourceDirectory).ProviderPath
if (!(Test-Path -LiteralPath $root -PathType Container)) { throw 'Select a local vendor directory.' }
foreach ($file in Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {$_.Extension -in '.dll','.exe'} | Sort-Object FullName) {
    $architecture = try {
        switch (Get-PeMachine $file.FullName) {
            0x014C {'x86'} 0x8664 {'x64'} 0xAA64 {'ARM64'} default {'Unknown'}
        }
    } catch { 'Invalid' }
    $signatureStatus = try { [string](Get-AuthenticodeSignature -LiteralPath $file.FullName).Status } catch { 'Unavailable: ' + $_.Exception.Message }
    [pscustomobject]@{
        RelativePath = $file.FullName.Substring($root.TrimEnd('\').Length).TrimStart('\')
        Architecture = $architecture
        SHA256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        FileVersion = $file.VersionInfo.FileVersion
        SignatureStatus = $signatureStatus
        Qualification = 'Inventory only; no ABI or device support verified'
    }
}
