# Offline tests

Run in Windows PowerShell 5.1 or PowerShell 7 from the repository root:

```powershell
powershell -NoProfile -File .\tests\Test-OfflineBoundary.ps1
powershell -NoProfile -File .\tests\Test-Core.ps1
```

Tests use synthetic files and simulated security samples. Windows additionally exercises the OS-only inventory with a synthetic debugger directory; no MCU or programmer is needed. No vendor code is loaded or executed.

For a physical USB-only smoke test, disconnect the target, plug in the Multilink and run:

```powershell
powershell -NoProfile -File .\tools\Inspect-Host.ps1 -Json
```

Inspect the listed candidate, error code, driver service and presence; no probe-open attempt is made. Review JSON for private PC name/device identifiers before sharing. See [backend qualification](../docs/PEMICRO-BACKEND.md) for subsequent hardware gates. GUI module self-test does not exercise WinForms rendering or interactive controls.
