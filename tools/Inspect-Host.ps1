#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
<#
.SYNOPSIS
Offline P&E Multilink / CodeWarrior host inventory.
.DESCRIPTION
No target I/O, debugger launch, driver installation or hardware changes.
Listed devices and runtime locations are candidates only, not qualified probes.
#>
[CmdletBinding()]
param([switch]$Json,[string[]]$AdditionalRoot=@())
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$issues = New-Object 'System.Collections.Generic.List[string]'
$devices = @()
try {
    $devices = @(Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction Stop | ForEach-Object {
        $d = $_
        $name = [string]$d.Name
        $maker = [string]$d.Manufacturer
        $id = [string]$d.PNPDeviceID
        $hardware = (@($d.HardwareID) -join ' ')
        # P&E VID 1357 is a candidate match, not proof of model/HCS08 support.
        # Exclude known USBDM/Pico identities; never send its USB requests.
        if ("$id $hardware $name $maker" -notmatch '(?i)USBDM|VID_16D0' -and
            ("$id $hardware" -match '(?i)VID_1357' -or "$name $maker" -match '(?i)P&E Micro|PEMicro|Multilink')) {
            [pscustomobject]@{
                Name=$name; Manufacturer=$maker; PnpDeviceId=$id
                Status=[string]$d.Status; Service=[string]$d.Service
                ConfigManagerErrorCode=$d.ConfigManagerErrorCode
                Present=$d.Present
                Qualification='Candidate only'
            }
        }
    })
} catch { $issues.Add('PnP inventory failed: '+$_.Exception.Message) }

# Search immediate vendor directories and their immediate children, not the
# entire drive. Portable copies may be supplied as explicit additional roots.
$roots = @()
foreach ($base in @($env:ProgramFiles,[Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),'C:\Freescale','C:\NXP')) {
    if (!$base -or !(Test-Path -LiteralPath $base -PathType Container)) { continue }
    if ((Split-Path -Leaf $base) -match '(?i)Freescale|NXP') {$roots += $base}
    try {
        $roots += @(Get-ChildItem -LiteralPath $base -Directory | Where-Object {$_.Name -match '(?i)CodeWarrior|Freescale|NXP|PEmicro|P&E'} | ForEach-Object FullName)
    } catch { $issues.Add('Install discovery failed: '+$_.Exception.Message) }
}
$roots += @($AdditionalRoot)
$locations = @()
foreach ($root in @($roots | Select-Object -Unique)) {
    if (!$root -or !(Test-Path -LiteralPath $root -PathType Container)) {continue}
    try {
        $root=(Resolve-Path -LiteralPath $root).ProviderPath
        $scan=@($root)+@(Get-ChildItem -LiteralPath $root -Directory | ForEach-Object FullName)
        foreach ($dir in $scan) {
            foreach ($relative in @('HIWAVE.exe','Prog\HIWAVE.exe','bin\IDE.exe','eclipse.exe','cwide.exe','eclipse\cwide.exe','eclipse\eclipse.exe')) {
                $candidate=Join-Path $dir $relative
                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $item=Get-Item -LiteralPath $candidate
                    $locations += [pscustomobject]@{Path=$item.FullName;FileVersion=$item.VersionInfo.FileVersion;Note='Candidate only; HCS08 support not verified'}
                }
            }
        }
    } catch {$issues.Add("Runtime discovery failed for $root : "+$_.Exception.Message)}
}
$inventory = [pscustomobject]@{
    Timestamp=(Get-Date).ToString('o')
    Host=$env:COMPUTERNAME
    OperatingSystem=[Environment]::OSVersion.VersionString
    ProbeCandidates=@($devices)
    CodeWarriorCandidates=@($locations | Sort-Object Path -Unique)
    Warnings=@($issues.ToArray())
    TargetContacted=$false
    TargetModified=$false
}
if ($Json) {$inventory | ConvertTo-Json -Depth 6}
else {
    Write-Host 'P&E / CodeWarrior offline host inventory (no target operations)'
    $inventory | Select-Object Host,Timestamp,OperatingSystem,TargetContacted,TargetModified | Format-List | Out-Host
    if ($inventory.ProbeCandidates.Count){$inventory.ProbeCandidates | Format-Table -AutoSize | Out-Host}
    else {Write-Host 'No P&E candidate devices discovered.'}
    if ($inventory.CodeWarriorCandidates.Count){$inventory.CodeWarriorCandidates | Format-Table -AutoSize | Out-Host}
    else {Write-Host 'No debugger executables discovered; use -AdditionalRoot for portable copies.'}
    foreach ($issue in $inventory.Warnings){Write-Warning $issue}
}
