#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Original offline-only frontend, based on the USBDM-Pi WinForms approach.
[CmdletBinding()]
param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src/Hcs08.Core.psm1') -Force
Import-Module (Join-Path $root 'src/backends/Pemicro.psm1') -Force
if ($SelfTest) {
    $status=Get-PemicroBackendStatus
    if($status.CanAttach -or $status.CanRead -or $status.CanProgram){throw 'Unexpected live capability.'}
    Write-Output 'Offline GUI module initialization passed.'
    return
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$f=New-Object Windows.Forms.Form
$f.Text='P&E Multilink | HCS08 Offline Diagnostics'
$f.ClientSize=New-Object Drawing.Size(850,550)
$f.MinimumSize=$f.Size
$f.StartPosition='CenterScreen'
$f.AutoScaleMode='Dpi'
function Add-Label([string]$Text,[int]$Y) {
    $c=New-Object Windows.Forms.Label
    $c.Text=$Text; $c.SetBounds(16,$Y,812,24);$f.Controls.Add($c)
}
function Add-Field([int]$Y) {
    $c=New-Object Windows.Forms.TextBox
    $c.SetBounds(16,$Y,650,24);$f.Controls.Add($c);return $c
}
function Add-Button([string]$Text,[int]$X,[int]$Y,[int]$Width,[scriptblock]$Action) {
    $c=New-Object Windows.Forms.Button
    $c.Text=$Text;$c.SetBounds($X,$Y,$Width,32);$c.Tag=$Action
    $c.Add_Click({
        param($sender,$e)
        try { & $sender.Tag }
        catch { Add-Log ('ERROR: '+$_.Exception.Message) }
    })
    $f.Controls.Add($c)
}
function Add-Log([string]$Message) {
    $log.AppendText(('{0:HH:mm:ss} {1}' -f (Get-Date),$Message)+[Environment]::NewLine)
}
function Select-Image($Field) {
    $dlg=New-Object Windows.Forms.OpenFileDialog
    try {
        $dlg.Filter='QG8 images|*.bin;*.s19;*.srec;*.s28;*.s37;*.mot'
        if($dlg.ShowDialog() -eq 'OK'){$Field.Text=$dlg.FileName}
    } finally {$dlg.Dispose()}
}
Add-Label 'Offline only — live BDM, target security and programming are not implemented.' 12
Add-Label 'CodeWarrior / P&E runtime directory (optional; local installation or extracted copy)' 46
$runtime=Add-Field 70
Add-Button 'Browse folder' 680 66 148 {
    $dlg=New-Object Windows.Forms.FolderBrowserDialog
    try {if($dlg.ShowDialog() -eq 'OK'){$runtime.Text=$dlg.SelectedPath}}finally{$dlg.Dispose()}
}
Add-Button 'Detect host candidates' 16 100 200 {
    $argsForInventory=@{Json=$true}
    if($runtime.Text){$argsForInventory.AdditionalRoot=@($runtime.Text)}
    $result=& (Join-Path $root 'tools/Inspect-Host.ps1') @argsForInventory
    Add-Log ($result -join [Environment]::NewLine)
}
Add-Button 'Inventory local runtime' 224 100 200 {
    if(!$runtime.Text){throw 'Select a runtime directory.'}
    $result=@(& (Join-Path $root 'tools/Inspect-Runtime.ps1') -SourceDirectory $runtime.Text)
    if(!$result.Count){Add-Log 'No DLL/EXE candidates found.'}
    else {Add-Log ($result | Format-List | Out-String)}
}
Add-Label 'Existing local firmware file A (offline validation only)' 144
$first=Add-Field 168
Add-Button 'Browse' 680 164 148 {Select-Image $first}
Add-Label 'Existing local firmware file B (optional comparison)' 204
$second=Add-Field 228
Add-Button 'Browse' 680 224 148 {Select-Image $second}
Add-Button 'Validate and SHA-256' 16 260 200 {
    if(!$first.Text){throw 'Select file A.'}
    Add-Log (Get-Qg8ImageInfo $first.Text | Format-List | Out-String)
    Add-Log 'File validation only; does not establish successful chip readout.'
}
Add-Button 'Compare normalized bytes' 224 260 220 {
    if(!$first.Text -or !$second.Text){throw 'Select both files.'}
    Add-Log (Compare-Qg8Images $first.Text $second.Text | Format-List | Out-String)
}
$log=New-Object Windows.Forms.TextBox
$log.Multiline=$true;$log.ReadOnly=$true;$log.ScrollBars='Both';$log.WordWrap=$false
$log.SetBounds(16,307,812,227)
$log.Anchor='Top,Bottom,Left,Right'
$f.Controls.Add($log)
Add-Log ((Get-PemicroBackendStatus).Reason)
Add-Log 'No target will be contacted. Results remain local.'
try {[void]$f.ShowDialog()}finally{$f.Dispose()}
