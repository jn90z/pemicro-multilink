#Requires -Version 5.1
# SPDX-License-Identifier: GPL-2.0-or-later
# Explicitly offline backend until an independently documented P&E interface
# is qualified. No guessed DLL exports, native imports or USB transfers.
Set-StrictMode -Version Latest

function Get-PemicroBackendStatus {
    [pscustomobject]@{
        Name = 'P&E Multilink'
        Mode = 'Host inspection only'
        CanAttach = $false
        CanRead = $false
        CanProgram = $false
        Reason = 'No qualified HCS08 Multilink API or debugger integration yet.'
    }
}
Export-ModuleMember -Function Get-PemicroBackendStatus
