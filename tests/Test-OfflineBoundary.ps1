#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Structural regression checks: the current program must remain offline-only.
# Not a security sandbox or proof of hardware behavior for a future backend.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$paths=@('src/Hcs08.Core.psm1','src/backends/Pemicro.psm1','gui/PEMicro-Multilink.ps1','tools/Inspect-Host.ps1','tools/Inspect-Runtime.ps1')
foreach($path in $paths){
    $full=Join-Path $root $path
    $tokens=$null;$errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile($full,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw "$path parse errors: $($errors | Out-String)"}
    $text=[IO.File]::ReadAllText($full)
    if($text -match '(?i)DllImport|USBDM_(Open|Connect|ReadMemory|WriteMemory|SetTarget)|ProbeDiagnosticUsb|libusb|Start-Process|Invoke-Expression|msiexec|devcon|pnputil|WriteAllBytes|WriteAllLines'){
        throw "Offline boundary violation in $path"
    }
    foreach($cmd in $ast.FindAll({param($node) $node -is [System.Management.Automation.Language.CommandAst]},$true)){
        if($cmd.GetCommandName() -in 'Invoke-WebRequest','Invoke-RestMethod','curl','curl.exe','Set-Content','Out-File','Remove-Item','Set-PnpDevice','Disable-PnpDevice','Enable-PnpDevice'){
            throw "Unexpected command in $path : $($cmd.GetCommandName())"
        }
    }
}
& (Join-Path $root 'gui/PEMicro-Multilink.ps1') -SelfTest
Write-Output 'Offline boundary and syntax tests passed.'
