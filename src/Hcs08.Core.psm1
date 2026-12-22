#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Adapted from jn90z/USBDM-Pi gui/USBDM-Pi.ps1 at 2d0e70ccf80c570d880ade0d4fda39e1c92e144f.
# Pure offline helpers. No native API, device handle, external process or target I/O.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:FlashStart = 0xE000
$script:FlashSize = 8192
$script:FlashEnd = 0xFFFF
$script:NvoptOffset = 0xFFBF - $script:FlashStart

function Test-RegisterByte($Value) {
    # Reject implicit coercion of text, booleans, floating point or null.
    return (($Value -is [byte] -or $Value -is [int16] -or $Value -is [uint16] -or
        $Value -is [int32] -or $Value -is [uint32] -or $Value -is [int64] -or
        $Value -is [uint64] -or $Value -is [sbyte]) -and $Value -ge 0 -and $Value -le 255)
}

function Get-Qg8SecurityState {
    param([System.Collections.IDictionary]$First,[System.Collections.IDictionary]$Second)
    # The original classifier assumes well-formed native samples. Validate all
    # fields here; missing/invalid samples must never become an unsecured result.
    foreach ($sample in @($First,$Second)) {
        if ($null -eq $sample -or -not $sample.Contains('TransportOk') -or
            $sample.TransportOk -isnot [bool] -or -not $sample.TransportOk) { return 'UNKNOWN' }
        foreach ($field in @('SDIDH','SDIDL','FOPT','FPROT')) {
            if (-not $sample.Contains($field) -or -not (Test-RegisterByte $sample[$field])) { return 'UNKNOWN' }
        }
    }
    $id1=(($First.SDIDH -band 15) -shl 8) -bor $First.SDIDL
    $id2=(($Second.SDIDH -band 15) -shl 8) -bor $Second.SDIDL
    if($id1 -ne 9 -or $id2 -ne 9 -or $First.FOPT -ne $Second.FOPT -or
       $First.FPROT -ne $Second.FPROT -or ($First.FOPT -band 0x3C)){return 'UNKNOWN'}
    if(($First.FOPT -band 3) -eq 2){return 'UNSECURED'}
    return 'SECURED'
}

function Assert-Qg8PreservationPolicy {
    param([System.Collections.IDictionary]$First,[System.Collections.IDictionary]$Second,
        [switch]$QualifiedBackend,[switch]$ConfirmedQg8)
    # Future backend policy only; no method here opens a probe or reads flash.
    # QG8/QG4 share a family ID; exact capacity must be independently confirmed.
    if (-not $QualifiedBackend) { throw 'Backend is not qualified for live preservation.' }
    if (-not $ConfirmedQg8) { throw 'Exact MC9S08QG8 variant not confirmed.' }
    $state = Get-Qg8SecurityState $First $Second
    if ($state -ne 'UNSECURED') { throw "Security $state; flash read refused." }
}

function Assert-Qg8Image([byte[]]$Bytes) {
    if ($null -eq $Bytes -or $Bytes.Length -ne $script:FlashSize) { throw 'Expected exactly 8192 bytes.' }
    $different = $false
    foreach ($value in $Bytes) { if ($value -ne $Bytes[0]) { $different = $true; break } }
    if (-not $different) { throw 'Uniform image; possible failed read. Not accepted as a backup.' }
}

function Read-Qg8Image([string]$Path) {
    # Offline normalization of a user-selected file, not a chip read.
    $extension = [IO.Path]::GetExtension($Path)
    if ($extension -eq '.bin') {
        if ((Get-Item -LiteralPath $Path -ErrorAction Stop).Length -ne $script:FlashSize) { throw 'Expected exactly 8192 bytes.' }
        $bytes = [IO.File]::ReadAllBytes($Path)
    } elseif ($extension -in '.s19','.srec','.s28','.s37','.mot') {
        # The parent implementation validates checksum/range/overlap. Here also
        # validate metadata type, declared count, record ordering and termination.
        if ((Get-Item -LiteralPath $Path -ErrorAction Stop).Length -gt 1048576) { throw 'S-record file is unexpectedly large.' }
        $bytes = New-Object byte[] $script:FlashSize
        $seen = New-Object bool[] $script:FlashSize
        $written=0; $records=0; $header=$false; $countSeen=$false; $terminated=$false
        $dataType = ''
        # Read eagerly after the size guard. Windows PowerShell may retain a
        # lazy iterator's file handle on a rejected record.
        foreach ($raw in [IO.File]::ReadAllLines($Path)) {
            $line = $raw.Trim()
            if (!$line) { continue }
            if ($terminated) { throw 'Record following termination.' }
            if ($line -notmatch '^S[0-9][0-9A-Fa-f]+$' -or ($line.Length % 2) -or $line.Length -gt 514) { throw 'Invalid S-record.' }
            $t=[string]$line[1]
            $n=switch($t){'0'{2}'1'{2}'2'{3}'3'{4}'5'{2}'6'{3}'7'{4}'8'{3}'9'{2}default{throw 'Unsupported S-record type.'}}
            $v=@(for($i=2;$i -lt $line.Length;$i+=2){[Convert]::ToByte($line.Substring($i,2),16)})
            if ($v.Count -lt ($n+2) -or $v[0] -ne ($v.Count-1) -or ((($v | Measure-Object -Sum).Sum -band 255) -ne 255)) { throw 'S-record checksum or length error.' }
            $a=[long]0
            for($j=1;$j -le $n;$j++){$a=$a*256+$v[$j]}
            $payload=$v.Count-$n-2
            switch ($t) {
                '0' {
                    if($header -or $records -ne 0 -or $countSeen -or $a -ne 0){throw 'Invalid S0 header.'}
                    $header=$true
                }
                {$_ -in '1','2','3'} {
                    if($countSeen -or $payload -eq 0 -or ($dataType -and $dataType -ne $t)){throw 'Invalid data record ordering/type.'}
                    $dataType=$t
                    if($a -lt $script:FlashStart -or ($a+$payload-1) -gt $script:FlashEnd){throw 'Outside QG8 flash.'}
                    for($j=0;$j -lt $payload;$j++){
                        $offset=[int]($a-$script:FlashStart+$j)
                        if($seen[$offset]){throw 'Overlapping records.'}
                        $seen[$offset]=$true; $bytes[$offset]=$v[$n+1+$j]; $written++
                    }
                    $records++
                }
                {$_ -in '5','6'} {
                    if($countSeen -or $records -eq 0 -or $payload -ne 0 -or $a -ne $records){throw 'Invalid S-record count.'}
                    $countSeen=$true
                }
                {$_ -in '7','8','9'} {
                    $expected=switch($dataType){'1'{'9'}'2'{'8'}'3'{'7'}default{''}}
                    if($payload -ne 0 -or $expected -ne $t){throw 'Invalid S-record termination.'}
                    $terminated=$true
                }
            }
        }
        if($written -ne $script:FlashSize -or -not $terminated){throw 'Complete 8192-byte flash image and termination required.'}
    } else { throw 'Select a BIN or supported Motorola S-record file.' }
    Assert-Qg8Image $bytes
    return ,$bytes
}

function Get-FirmwareHash([byte[]]$Bytes){
    $h=[Security.Cryptography.SHA256]::Create()
    try{return ([BitConverter]::ToString($h.ComputeHash($Bytes))).Replace('-','')}finally{$h.Dispose()}
}

function Get-Qg8ImageInfo([string]$Path) {
    $bytes = Read-Qg8Image $Path
    [pscustomobject]@{
        Bytes = $bytes.Length
        SHA256 = Get-FirmwareHash $bytes
        NVOPT = ('0x{0:X2}' -f $bytes[$script:NvoptOffset])
        # This describes a stored file byte only, not live chip security.
        LiveSecurity = 'UNKNOWN'
        TargetContacted = $false
    }
}

function Compare-Qg8Images([string]$First,[string]$Second) {
    $a = Read-Qg8Image $First; $b = Read-Qg8Image $Second
    $different = 0
    for($i=0;$i -lt $a.Length;$i++){if($a[$i] -ne $b[$i]){$different++}}
    [pscustomobject]@{
        Match = ($different -eq 0)
        DifferentBytes = $different
        FirstSHA256 = Get-FirmwareHash $a
        SecondSHA256 = Get-FirmwareHash $b
        TargetContacted = $false
    }
}

function Get-PeMachine([string]$Path){
    $stream=[IO.File]::OpenRead($Path)
    try{
        $reader=New-Object IO.BinaryReader($stream)
        if($stream.Length -lt 64 -or $reader.ReadUInt16() -ne 0x5A4D){throw 'Invalid PE DOS header'}
        $stream.Position=60
        $offset=$reader.ReadUInt32()
        if($offset -lt 64 -or [long]$offset -gt ($stream.Length-6)){throw 'Invalid PE header offset'}
        $stream.Position=$offset
        if($reader.ReadUInt32() -ne 0x4550){throw 'Invalid PE signature'}
        return $reader.ReadUInt16()
    }finally{$stream.Dispose()}
}

Export-ModuleMember -Function Get-Qg8SecurityState,Assert-Qg8PreservationPolicy,Read-Qg8Image,Get-Qg8ImageInfo,Compare-Qg8Images,Get-PeMachine
