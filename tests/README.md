# Offline smoke-test checklist

No physical target, USB driver or vendor application is required to test the host inventory script.

Run from the repository root on Windows PowerShell 5.1 or PowerShell 7:

```powershell
powershell -NoProfile -File .\tools\Inspect-Host.ps1
powershell -NoProfile -File .\tools\Inspect-Host.ps1 -Json
```

Verify that output states `TargetContacted: false` and `TargetModified: false`, that PnP names/IDs (if present) correspond to the installed probe, and that CodeWarrior folders are reported as **candidates**, not proof of MCU support. The script must not launch a debugger, reset any device, flash a chip, or install drivers.

Do not publish JSON output containing your PC name or full PnP device IDs without reviewing it. The diagnostic code has not yet been run on a Windows host through this repository.

Next: add mock-based Pester tests and test on a real Windows host. BDM operations must remain gated until a disposable test target and exact adapter header are validated.
