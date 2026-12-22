#requires -Version 5.1
<#
.SYNOPSIS
    Offline P&E Multilink / CodeWarrior host inventory.
.DESCRIPTION
    Inspects currently installed PnP devices and commonly used CodeWarrior install locations.
    Does not open a target debug session, connect to a debugger, execute an external program,
    install a driver, or modify target flash. No administrator rights should be required for
    the basic inspection; the output depends on normal Windows user permissions.
.EXAMPLE
    powershell -NoProfile -File .\tools\Inspect-Host.ps1
.EXAMPLE
    powershell -NoProfile -File .\tools\Inspect-Host.ps1 -Json
#>
[CmdletBinding()]
param([switch]$Json)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-HostInventory {
    $deviceInfo = @()
    try {
        $devices = @(Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction Stop)
        foreach ($device in $devices) {
            $displayName = [string]$device.Name
            $hardwareIdText = (@($device.HardwareID) -join ' ')
            if ($displayName -match '(?i)P&E|PEMicro|Multilink|USB.BDM|USBDM' -or
                $hardwareIdText -match '(?i)P&E|PEMicro|Multilink|USBDM') {
                $deviceInfo += [pscustomobject]@{
                    Name = $displayName
                    Manufacturer = [string]$device.Manufacturer
                    PnpDeviceId = [string]$device.PNPDeviceID
                    Status = [string]$device.Status
                }
            }
        }
    } catch {
        Write-Warning ('Cannot enumerate PnP devices: ' + $_.Exception.Message)
    }

    $roots = @(
        $env:ProgramFiles,
        ${env:ProgramFiles(x86)},
        'C:\Freescale',
        'C:\NXP'
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique

    $installs = @()
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        $candidates = @()
        try {
            $candidates = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction Stop |
                Where-Object { $_.Name -match '(?i)CodeWarrior|Freescale|NXP' })
        } catch {
            Write-Warning ('Cannot list directory ' + $root + ': ' + $_.Exception.Message)
        }
        foreach ($dir in $candidates) {
            $installs += [pscustomobject]@{
                Path = $dir.FullName
                Note = 'Candidate only; tools and device support not verified'
            }
        }
    }

    [pscustomobject]@{
        Timestamp = (Get-Date).ToString('o')
        Host = $env:COMPUTERNAME
        OperatingSystem = [Environment]::OSVersion.VersionString
        ProbeCandidates = @($deviceInfo)
        CodeWarriorCandidates = @($installs)
        TargetContacted = $false
        TargetModified = $false
    }
}

$inventory = Get-HostInventory
if ($Json) {
    $inventory | ConvertTo-Json -Depth 6
} else {
    Write-Host 'P&E / CodeWarrior offline host inventory (no target operations)'
    Write-Host ('Host: ' + $inventory.Host)
    Write-Host ('Time: ' + $inventory.Timestamp)
    Write-Host ''
    Write-Host 'Probe candidates:'
    if ($inventory.ProbeCandidates.Count -eq 0) { Write-Host '  None discovered in currently enumerated PnP devices.' }
    else { $inventory.ProbeCandidates | Format-Table Name, Status, Manufacturer, PnpDeviceId -AutoSize | Out-Host }
    Write-Host 'CodeWarrior installation candidates:'
    if ($inventory.CodeWarriorCandidates.Count -eq 0) { Write-Host '  None found in common installation roots.' }
    else { $inventory.CodeWarriorCandidates | Format-Table Path, Note -AutoSize | Out-Host }
    Write-Host ''
    Write-Host 'No debugger launched and no target operations performed.'
}
