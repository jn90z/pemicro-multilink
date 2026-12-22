#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Adapted test cases from the USBDM-Pi self-test and preservation gate.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src/Hcs08.Core.psm1') -Force
Import-Module (Join-Path $root 'src/backends/Pemicro.psm1') -Force
function Assert-Equal($Actual,$Expected,[string]$Context) {
    if ($Actual -cne $Expected) {throw "$Context : expected $Expected, got $Actual"}
}
function Assert-Rejected([scriptblock]$Action,[string]$Context) {
    $failed=$false
    try { & $Action | Out-Null } catch {$failed=$true}
    if(!$failed){throw "$Context : expected rejection"}
}

$a=@{TransportOk=$true;SDIDH=0;SDIDL=9;FOPT=2;FPROT=255}
for($i=0;$i -lt 256;$i++){
    $a.FOPT=$i
    $expected=if($i -band 0x3C){'UNKNOWN'}elseif(($i -band 3) -eq 2){'UNSECURED'}else{'SECURED'}
    Assert-Equal (Get-Qg8SecurityState $a $a) $expected "FOPT $i"
}
$a.FOPT=2
foreach($case in @(
    @{Field='TransportOk';Value=$false},
    @{Field='TransportOk';Value='true'},
    @{Field='SDIDL';Value=0},
    @{Field='SDIDL';Value='9'},
    @{Field='FOPT';Value=3},
    @{Field='FOPT';Value=258},
    @{Field='FPROT';Value=0},
    @{Field='FPROT';Value=$null}
)){
    $b=$a.Clone();$b[$case.Field]=$case.Value
    Assert-Equal (Get-Qg8SecurityState $a $b) 'UNKNOWN' "Invalid $($case.Field)"
    Assert-Rejected {Assert-Qg8PreservationPolicy $a $b -QualifiedBackend -ConfirmedQg8} 'Invalid observation gate'
}
$b=$a.Clone();$b.Remove('FOPT')
Assert-Equal (Get-Qg8SecurityState $a $b) 'UNKNOWN' 'Missing field'
Assert-Equal (Get-Qg8SecurityState $a $null) 'UNKNOWN' 'Missing sample'
$b=$a.Clone();$b.SDIDH=0xF0
Assert-Equal (Get-Qg8SecurityState $a $b) 'UNSECURED' 'Ignored upper nibble'
$b=$a.Clone();$b.FPROT=0
Assert-Equal (Get-Qg8SecurityState $b $b) 'UNSECURED' 'Block protection independent'
$b=$a.Clone();$b.FOPT=3
Assert-Rejected {Assert-Qg8PreservationPolicy $b $b -QualifiedBackend -ConfirmedQg8} 'Secured device'
Assert-Rejected {Assert-Qg8PreservationPolicy $a $a -ConfirmedQg8} 'Unqualified backend'
Assert-Rejected {Assert-Qg8PreservationPolicy $a $a -QualifiedBackend} 'Unconfirmed variant'
Assert-Qg8PreservationPolicy $a $a -QualifiedBackend -ConfirmedQg8
Assert-Rejected {Assert-Qg8PreservationPolicy $b $b -QualifiedBackend -ConfirmedQg8} 'No cached security authorization'
$status=Get-PemicroBackendStatus
foreach($flag in @('CanAttach','CanRead','CanProgram')){Assert-Equal $status.$flag $false $flag}

# Fixtures are synthetic and live only in a new temporary directory.
function New-Record([string]$Type,[int[]]$Address,[byte[]]$Payload){
    $v=@($Address.Count+$Payload.Count+1)+@($Address)+@($Payload)
    $checksum=255-((($v|Measure-Object -Sum).Sum)-band 255)
    return ('S'+$Type+(($v+@($checksum)|ForEach-Object {$_.ToString('X2')})-join ''))
}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('pemicro-test-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
try {
    $bin=Join-Path $temp 'sample.bin'
    $s19=Join-Path $temp 'sample.s19'
    $bad=Join-Path $temp 'bad.s19'
    $bytes=New-Object byte[] 8192
    for($i=0;$i -lt $bytes.Length;$i++){$bytes[$i]=[byte]($i%251)}
    [IO.File]::WriteAllBytes($bin,$bytes)
    $rows=New-Object 'System.Collections.Generic.List[string]'
    $rows.Add('S0030000FC')
    for($i=0;$i -lt $bytes.Length;$i+=16){
        $address=0xE000+$i
        $rows.Add((New-Record '1' @(($address -shr 8),($address -band 255)) $bytes[$i..($i+15)]))
    }
    $rows.Add('S5030200FA') # S5 count: 512 records
    $rows.Add('S9030000FC')
    [IO.File]::WriteAllLines($s19,$rows.ToArray())
    $result=Compare-Qg8Images $bin $s19
    Assert-Equal $result.Match $true 'BIN / S19 equality'
    Assert-Equal $result.DifferentBytes 0 'Byte equality'
    Assert-Equal $result.FirstSHA256 (Get-FileHash -LiteralPath $bin -Algorithm SHA256).Hash 'SHA256'
    Assert-Equal (Get-Qg8ImageInfo $bin).LiveSecurity 'UNKNOWN' 'Offline does not establish live security'
    $changed=Join-Path $temp 'changed.bin'
    $bytes[0]=99;[IO.File]::WriteAllBytes($changed,$bytes)
    Assert-Equal (Compare-Qg8Images $bin $changed).DifferentBytes 1 'Different byte'

    $fixture=$rows.ToArray()
    $corrupt=$fixture.Clone();$corrupt[1]=$corrupt[1].Substring(0,$corrupt[1].Length-2)+'00'
    [IO.File]::WriteAllLines($bad,$corrupt)
    Assert-Rejected {Read-Qg8Image $bad} 'Bad checksum'
    [IO.File]::WriteAllLines($bad,@($fixture[0],$fixture[1]) + $fixture[1..($fixture.Count-1)])
    Assert-Rejected {Read-Qg8Image $bad} 'Overlap'
    [IO.File]::WriteAllLines($bad,$fixture[0..($fixture.Count-2)])
    Assert-Rejected {Read-Qg8Image $bad} 'Missing termination'
    [IO.File]::WriteAllLines($bad,@($fixture[0]) + $fixture[2..($fixture.Count-1)])
    Assert-Rejected {Read-Qg8Image $bad} 'Incomplete data'
    $outside=$fixture.Clone();$outside[1]=New-Record '1' @(0xDF,0xFF) $bytes[0..15]
    [IO.File]::WriteAllLines($bad,$outside)
    Assert-Rejected {Read-Qg8Image $bad} 'Outside flash'
    $wrongCount=$fixture.Clone();$wrongCount[$fixture.Count-2]='S5030201F9'
    [IO.File]::WriteAllLines($bad,$wrongCount)
    Assert-Rejected {Read-Qg8Image $bad} 'Count mismatch'
    [IO.File]::WriteAllLines($bad,$fixture+@('S9030000FC'))
    Assert-Rejected {Read-Qg8Image $bad} 'Record after termination'
    [IO.File]::WriteAllBytes($changed,(New-Object byte[] 8191))
    Assert-Rejected {Read-Qg8Image $changed} 'Short binary'
    [IO.File]::WriteAllBytes($changed,(New-Object byte[] 8192))
    Assert-Rejected {Read-Qg8Image $changed} 'Uniform binary'
    $uniform=New-Object byte[] 8192; for($i=0;$i -lt $uniform.Length;$i++){$uniform[$i]=0xA5}
    [IO.File]::WriteAllBytes($changed,$uniform)
    Assert-Rejected {Read-Qg8Image $changed} 'Other uniform byte'

    $pe=Join-Path $temp 'synthetic.dll'
    $header=New-Object byte[] 70
    $header[0]=0x4D;$header[1]=0x5A;$header[60]=64
    $header[64]=0x50;$header[65]=0x45;$header[68]=0x64;$header[69]=0x86
    [IO.File]::WriteAllBytes($pe,$header)
    Assert-Equal (Get-PeMachine $pe) 0x8664 'x64 PE header'
    $header[68]=0x4C;$header[69]=0x01;[IO.File]::WriteAllBytes($pe,$header)
    Assert-Equal (Get-PeMachine $pe) 0x014C 'x86 PE header'
    $header[60]=255;[IO.File]::WriteAllBytes($pe,$header)
    Assert-Rejected {Get-PeMachine $pe} 'Out of bounds PE header'

    # Host discovery can inspect a fake local installation without executing
    # any file, proof only of inventory behavior, not hardware compatibility.
    if($env:OS -eq 'Windows_NT'){
        [IO.File]::WriteAllBytes((Join-Path $temp 'HIWAVE.exe'),$header)
        $hostReport=(& (Join-Path $root 'tools/Inspect-Host.ps1') -Json -AdditionalRoot $temp | ConvertFrom-Json)
        Assert-Equal $hostReport.TargetContacted $false 'Host inventory contact'
        Assert-Equal $hostReport.TargetModified $false 'Host inventory modification'
        $found=@($hostReport.CodeWarriorCandidates | Where-Object {$_.Path -eq (Join-Path $temp 'HIWAVE.exe')})
        Assert-Equal $found.Count 1 'Explicit runtime directory discovery'
        $report=@(& (Join-Path $root 'tools/Inspect-Runtime.ps1') -SourceDirectory $temp)
        Assert-Equal $report.Count 2 'Runtime inventory'
        foreach($item in $report){Assert-Equal $item.Architecture 'Invalid' 'Invalid PE architecture'}
    }
} finally {Remove-Item -LiteralPath $temp -Recurse -Force}
Write-Output 'Core synthetic tests passed (256 FOPT cases, preservation refusal, image integrity, PE bounds, host inventory).'
