# P&E Multilink + MC9S08QG8

An experimental Windows **firmware-preserving** utility and investigation of using an existing P&E USB Multilink to communicate with the NXP/Freescale **MC9S08QG8** through background debug mode (BDM). The repository will explore supported CodeWarrior debugger workflows and independently licensed open-source options. This project is **not** a working programmer yet.

> [!CAUTION]
> Do not connect an irreplaceable programmed MCU until the debugger's connection scripts and settings have been inspected. **Do not mass erase, unsecure, auto-download/program firmware, or initialize flash.** The normal unsecured-chip recovery procedure may erase all flash. The project deliberately provides **no erase/program command** at this stage.

## Goals

1. Establish a known-good BDM connection with an **expendable** MC9S08QG8 test device.
2. Identify the exact P&E Multilink model, firmware, USB driver and debugger version.
3. Validate non-destructive target detection and BDM communication.
4. Determine whether the target is secured before attempting any memory access.
5. On an **unsecured** test device, read memory and export it without writing to flash.
6. If useful, build a small Windows launcher and diagnostics frontend that wraps a legally installed vendor debugger; document all dependencies.
7. Compare against open-source USBDM-based approaches without confusing USBDM's USB protocol with P&E Multilink's proprietary USB protocol.

## Current status and quick start

The offline application is implemented; **live BDM is not implemented**. It includes a PowerShell WinForms GUI, host/device and local vendor runtime inventory, complete QG8 image validation, SHA-256 and byte-by-byte comparison. A separated pure security classifier and preservation policy are exercised using synthetic tests; they have no target connection. [Windows CI](https://github.com/jn90z/pemicro-multilink/actions) runs both PowerShell versions.

From the repository root on Windows, with target disconnected:

```powershell
powershell -NoProfile -STA -File .\gui\PEMicro-Multilink.ps1
powershell -NoProfile -File .\tools\Inspect-Host.ps1 -Json
powershell -NoProfile -File .\tools\Inspect-Runtime.ps1 -SourceDirectory 'C:\Path\To\CodeWarrior'
```

The GUI never launches vendor executables or opens the probe. The first usable target workflow is gated on exact Multilink hardware and a qualified debugger path. No admin rights are normally needed for the inventory itself. If execution is blocked by workplace policy, use the approved IT procedure.

For the extracted IDE setup, see the [CodeWarrior 11.1 step-by-step walkthrough](#portable-codewarrior-111-step-by-step-bench-setup) below.

See [reuse audit](docs/REUSE-AUDIT.md), [backend qualification](docs/PEMICRO-BACKEND.md), and [tests](tests/README.md).

## Current milestones

- [x] Initialize repository and document project constraints.
- [ ] Confirm exact Multilink model/revision and HCS08 BDM header orientation from its manual.
- [x] Verify MCU TSSOP-16 signal numbers from NXP datasheet (actual part orientation/fixture still to verify).
- [ ] Build a powered breakout or TSSOP-16 test socket with a close 100 nF VDD/VSS bypass capacitor.
- [ ] Verify the chosen supply voltage, MCU absolute maximum ratings and Multilink target-voltage compatibility.
- [x] Implement OS-only P&E USB candidate and runtime inspection (physical probe check still pending).
- [x] Extract reusable Pi logic at pinned commit with separate offline P&E backend.
- [x] Add GUI, synthetic regression suite and Windows CI configuration.
- [x] Launch extracted CodeWarrior MCU 11.1 and install HCS08/RS08 offline support.
- [x] Identify MC9S08QG8 and P&E Multilink connection in the project wizard.
- [x] Identify missing VC90 MFC dependency and document application-local runtime-copy workaround.
- [ ] Confirm clean debugger initialization, new project creation and RSE migration after runtime repair.
- [ ] Verify real Multilink enumeration and installed driver on user workstation.
- [ ] Test target connection using an expendable programmed device.
- [ ] Verify debugger scripts have no automatic erase, unsecure or download actions.
- [ ] Validate read-only device identification and security detection.
- [ ] Validate RAM/register reads on test firmware.
- [ ] Validate flash read/export from an **unsecured** test MCU and compare checksums.
- [ ] Document supported CodeWarrior versions, any required installed drivers, and licensing boundaries.
- [ ] Implement and qualify a real read-only P&E backend after debugger/API validation.
- [ ] Optional, separate stage: explicit opt-in programming of replaceable blank devices.

## Minimal bare-chip test setup

The MCU needs an external, regulated power supply. **USB power on the Multilink is not proof that the target is powered.** Use a known-good bench regulator or current-limited supply and connect a common ground. A 100 nF ceramic capacitor should sit close to the MCU power pins. Use a correctly pitched breakout/socket rather than bending fragile TSSOP leads, and check for shorts before powering on.

Signals to verify from the **specific MCU package pinout and specific Multilink model manual**:

| MCU signal | Purpose |
| --- | --- |
| VDD (pin 3) | Regulated target supply and voltage reference for the debugger |
| VSS (pin 4) | Target ground, tied to debugger ground |
| BKGD/MS (pin 2) | HCS08 background debug serial signal |
| RESET (pin 1) | Alternate reset function; cannot enter BDM special mode by itself on QG8 |

**Do not rely on an unverified wiring drawing.** Check pin 1 orientation of the package and the keyed debug connector. No 12 V should ever be applied directly to the bare MCU. Other I/O can remain unconnected for an initial basic BDM experiment, subject to the datasheet.

Factory-erased flash does **not** necessarily mean the MCU is unsecured: check the security byte behavior described in the reference manual. Never choose an 'unsecure' prompt on a device whose original firmware must be preserved.

## Portable CodeWarrior investigation

A copied CodeWarrior installation is **experimental, not a supported portable distribution**. Installed USB drivers, registry settings, license terms, compatible P&E Multilink generation and debugger modules may still be required. Do not redistribute vendor IDE files, libraries, drivers, or license files in this repository. Use official downloads and retain original licenses.

Test candidate routes in order:

1. An official, installed CodeWarrior edition that supports **HCS08 + the exact Multilink model**.
2. Its standalone debugger (such as HIWAVE for Classic editions), if present and permitted.
3. A documented portable-on-the-same-PC copy only after verifying dependencies and licensing.
4. A separately built, open-source USBDM-compatible target adapter (e.g., a Pico project), not assumed to control a P&E Multilink.

Record exact build/version numbers and any dialogs observed before claiming a feature works. The [step-by-step setup below](#portable-codewarrior-111-step-by-step-bench-setup) follows the extracted-installation route actually tried on the bench.

## Portable CodeWarrior 11.1: step-by-step bench setup

This is the setup path explored on Windows on **2026-12-22**, using Windows PowerShell 5.1, a user-writable extraction directory, and the NXP offline Special Edition installer. The IDE opened, HCS08 devices became selectable, and the P&E Multilink connection option appeared. The local runtime fix was reported to appear successful; a clean project creation and hardware validation are still pending.

> [!IMPORTANT]
> This is an experimental extracted installation, not an official portable edition or an alternative to required USB drivers. Follow the vendor licenses and your organization's software policy. Keep the MCU disconnected for **all** setup steps below. Do not use Debug, Download, Program, Erase, or Unsecure on a programmed target. The steps configure the development environment only.

### 1. Download the offline installer

1. Open [NXP's CodeWarrior downloads](https://www.nxp.com/design/design-center/software/development-software/codewarrior-development-tools/downloads:CW_DOWNLOADS).
2. Choose **CodeWarrior for Microcontrollers (MCUs) v11.1 Special Edition — Offline**. The [official download/license page](https://www.nxp.com/webapp/sps/download/license.jsp?colCode=CW_MCU_11_1_SE_OFF) may require an NXP account and license acceptance.
3. The tested package is build **181224**, identified by the extracted directory name `CW_MCU_v11.1_b181224_SE_Offline`. Use the offline package, not the web installer, so the architecture ZIPs are available locally.
4. Use [7-Zip](https://www.7-zip.org/) or an approved portable archive extractor if a system installation is unavailable. Do not run the CodeWarrior or driver installers as part of the extraction procedure.

The outer extracted package should contain the following. File sizes are approximate and included to help identify the tested distribution.

| File | Approx. size |
| --- | ---: |
| `Setup.exe` | 514 MB |
| `com.freescale.mcu11_1.hcs08_rs08.updatesite.zip` | 197 MB |
| `com.freescale.mcu11_1.coldfire.updatesite.zip` | 254 MB |
| `com.freescale.mcu11_1.dsc.updatesite.zip` | 200 MB |
| `com.freescale.mcu11_1.e200.updatesite.zip` | 111 MB |
| `com.freescale.mcu11_1.kinetis.updatesite.zip` | 459 MB |
| `com.freescale.mcu11_1.s12z.updatesite.zip` | 122 MB |

Only the HCS08/RS08 archive is needed for this experiment. Leave that update-site ZIP intact.

### 2. Extract the base IDE without running Setup.exe

Open `Setup.exe` as an archive in 7-Zip and extract its contents into a folder named `Setup` beside the update-site ZIPs. Preserve the directory structure; do not flatten the files.

```text
CW_MCU_v11.1_b181224_SE_Offline/
  Setup.exe
  com.freescale.mcu11_1.hcs08_rs08.updatesite.zip
  (other architecture ZIPs)
  Setup/
    $PLUGINSDIR/
    eclipse/
      cwide.exe
      cwidec.exe
      configuration/
      plugins/
      jre/
    gnu/
    MCU/
      bin/
      ccs/
      lib/
    uninst.exe.nsis
```

Open **Windows PowerShell 5.1** in the extracted `Setup` directory. For example, replace the placeholder with your actual path:

```powershell
Set-Location 'C:\Path\To\CW_MCU_v11.1_b181224_SE_Offline\Setup'
Start-Process -FilePath '.\eclipse\cwide.exe' -WorkingDirectory '.\eclipse'
Get-Process cwide,java,javaw -ErrorAction SilentlyContinue
```

Use a writable workspace if prompted. The process may appear as `cwide` without a separate Java process. Reaching the IDE is not proof that the debugger or its hardware dependencies are working.

### 3. Install HCS08/RS08 support into the extracted IDE

Initially, the New Bareboard Project wizard showed **Unknown Architecture/Family** and indicated that an architecture had to be installed. To add HCS08 support:

1. Dismiss any debugger initialization dialog and cancel the project wizard.
2. In the IDE, select **Help → Install New Software… → Add… → Archive…**.
3. Give the repository a name such as `HCS08_RS08_Offline` and select the original `com.freescale.mcu11_1.hcs08_rs08.updatesite.zip`, one level above `Setup`.
4. Disable contacting other update sites for dependencies. If the list appears empty, try clearing the grouping-by-category option.
5. Select the HCS08/RS08 feature, proceed through the installation prompts, review/accept the applicable terms, and restart the IDE.
6. Open **File → New → Bareboard Project**. The **S08** architecture and its HCS08 families should now appear. Filter for `MC9S08QG8` and select it under **S08 → HCS08Q Family**.

This architecture installation was observed to work. The diagnostic log also showed a legacy Java TLS protocol error when the IDE attempted to contact the online update site; this is separate from the native debugger failure below. Use the offline archive rather than weakening TLS or security settings.

### 4. Confirm the P&E plugins are present

From `Setup`, inspect the plugin folders and native libraries:

```powershell
Get-ChildItem .\eclipse\plugins -Directory -Filter 'com.pemicro*' |
    Select-Object -ExpandProperty Name

Get-ChildItem .\eclipse\plugins -Recurse -File |
    Where-Object {
        $_.FullName -match 'pemicro' -and
        $_.Extension -in '.dll','.exe','.inf','.sys'
    } |
    Select-Object -ExpandProperty FullName

Get-Content .\eclipse\plugins\com.pemicro.core_1.1.42\META-INF\MANIFEST.MF
Get-Content .\eclipse\plugins\com.pemicro.mcu.debug.pne_1.4.20\META-INF\MANIFEST.MF
```

The tested build included:

| Plugin | Native files discovered | Manifest classpath |
| --- | --- | --- |
| `com.pemicro.core_1.1.42` | `pemicro_jloader.dll`, `pemicro_jloaderh.dll` | `JLoader.jar` |
| `com.pemicro.mcu.debug.pne_1.4.20` | `pemicro_j08.dll`, `pemicro_j08h.dll`, `peosbdmv1.dll` | `pne.jar`, `HCS08.jar` |

The Java manifests show that these plugins depend on the Eclipse/Freescale environment. Their presence does **not** establish a documented callable DLL API, external-use licensing, installed USB drivers, or a working standalone backend.

### 5. Recognize the debugger and RSE initialization failures

During initial testing, CodeWarrior displayed **Debug Database Initialization** / **Error initializing Debug Database**. Its exported diagnostic ZIP contained event details, configuration information, and a workspace log. The workspace log identified an `UnsatisfiedLinkError` loading:

```text
eclipse\plugins\com.freescale.core.debugger.ddd_7.24.0.FSL_b14490\DebugDatabase.dll
```

Windows reported an incorrect side-by-side configuration. A project wizard could nevertheless show these connection choices:

- P&E Full Chip Simulation
- **P&E USB MultiLink Universal [FX] / USB MultiLink** (chosen for this experiment)
- P&E Cyclone
- Open Source BDM

Selecting the MCU and Multilink allowed the first project attempt to proceed. CodeWarrior then asked to migrate the launch configuration to RSE (Remote System Explorer). Selecting Smart Migration, without automatic future migration or reusing old configurations, resulted in:

```text
RSE Migration Failed
Migration failed for system "MC9S08QG8". Import file not found in project.
Couldn't resolve file: MC9S08QG8
```

Do not assume the project is usable merely because the device and connection are listed. The RSE error may be a consequence of the native database failure, but that remains to be demonstrated. Close the IDE and address the confirmed runtime issue first.

If collecting diagnostic ZIPs, keep them local and sanitize private paths, usernames, project details, and other workstation data before sharing. Do not commit them to this repository.

### 6. Identify the exact missing Visual C++ runtime

With CodeWarrior closed, query the Windows Application log:

```powershell
Get-WinEvent -FilterHashtable @{
    LogName = 'Application'
    ProviderName = 'SideBySide'
} -MaxEvents 5 |
    Format-List TimeCreated, Id, Message
```

The observed Event ID **33** reported the following missing native assembly for `DebugDatabase.dll`:

| Property | Observed value |
| --- | --- |
| Assembly | `Microsoft.VC90.MFC` |
| Architecture | `x86` |
| Version | `9.0.21022.8` |
| Public key token | `1fc8b3b9a1e18e3b` |
| Runtime generation | Microsoft Visual C++ 2008 |

The CodeWarrior process is 32-bit, even on 64-bit Windows. The latest x64 Visual C++ redistributable alone would not satisfy this dependency.

Find the installer-supplied runtime files:

```powershell
Get-ChildItem -Force -Recurse -File |
    Where-Object {
        $_.Name -match 'vcredist|msvcr\d+|msvcp\d+|Microsoft\.VC\d+|mfc90|mfcm90'
    } |
    Select-Object -ExpandProperty FullName
```

The extraction contains `$PLUGINSDIR\vcredist.msi` and `$PLUGINSDIR\vcredist_2008SP1_x86.exe`. More importantly, the CodeWarrior licensing plugin already contains complete local VC90 CRT and MFC assembly file sets:

```powershell
$src = Get-ChildItem .\eclipse\plugins -Directory -Filter 'com.freescale.core.ide.license_*'
Get-ChildItem $src.FullName -File |
    Where-Object { $_.Name -match 'mfc|msvc|manifest' } |
    Select-Object Name, Length

Get-ChildItem $src.FullName -Filter 'Microsoft.VC90*.manifest' |
    ForEach-Object {
        Write-Host $_.Name
        Get-Content $_.FullName
    }
```

For the tested plugin `com.freescale.core.ide.license_1.5.0.FSL_b181101`, both manifests specified `9.0.21022.8`, `x86` and token `1fc8b3b9a1e18e3b`. All seven DLL filenames referenced by the manifests were present.

### 7. Prepare application-local VC90 assemblies

The following walkthrough copies the **existing, matching** files from the extracted vendor package into the IDE executable folder and the native debug database plugin folder. It preserves the manifests, leaves Windows system folders and registry alone, and never overwrites a different existing file. This is an experimental workaround, not a replacement for installing vendor prerequisites where required.

Before running it, confirm the assembly identities and file set in the preceding step; do not use mismatched runtimes or download individual DLLs from third-party DLL sites. Run from `Setup` and ensure CodeWarrior is not running.

```powershell
if (Get-Process cwide -ErrorAction SilentlyContinue) {
    throw 'Close CodeWarrior before copying runtime files.'
}

$src = @(Get-ChildItem .\eclipse\plugins -Directory -Filter 'com.freescale.core.ide.license_*')
$ddd = @(Get-ChildItem .\eclipse\plugins -Directory -Filter 'com.freescale.core.debugger.ddd_*')
if ($src.Count -ne 1 -or $ddd.Count -ne 1) {
    throw 'Expected exactly one licensing plugin and one debugger database plugin.'
}

$files = @(
    'Microsoft.VC90.CRT.manifest'
    'Microsoft.VC90.MFC.manifest'
    'mfc90.dll'
    'mfc90u.dll'
    'mfcm90.dll'
    'mfcm90u.dll'
    'msvcm90.dll'
    'msvcp90.dll'
    'msvcr90.dll'
)

$destinations = @(
    (Resolve-Path .\eclipse).Path
    $ddd[0].FullName
)

# Check every source and existing destination before copying any file.
foreach ($file in $files) {
    $source = Join-Path $src[0].FullName $file
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Missing runtime file: $source"
    }

    $sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256 -ErrorAction Stop).Hash
    foreach ($dest in $destinations) {
        $target = Join-Path $dest $file
        if (Test-Path -LiteralPath $target) {
            $targetHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop).Hash
            if ($sourceHash -ne $targetHash) {
                throw "Existing file differs; stop and investigate: $target"
            }
        }
    }
}

foreach ($dest in $destinations) {
    foreach ($file in $files) {
        $target = Join-Path $dest $file
        if (-not (Test-Path -LiteralPath $target)) {
            Copy-Item -LiteralPath (Join-Path $src[0].FullName $file) -Destination $target -ErrorAction Stop
            Write-Host "Copied: $target" -ForegroundColor Green
        } else {
            Write-Host "Already exists and matched: $target"
        }
    }
}
```

These are the same nine files and two destinations used at the bench. The example adds count and hash preflight checks to the original manual copy procedure; those extra checks have not been run on the bench. Keep the copy output if you need to identify newly added files for rollback. Never remove files that were already present.

See [Microsoft's private-assembly search documentation](https://learn.microsoft.com/en-us/windows/win32/sbscs/assembly-searching-sequence) and [NXP's discussion of the CodeWarrior 11.1 debug database issue](https://community.nxp.com/t5/CodeWarrior-for-MCU/CW-11-1-Error-Error-initializing-Debug-Database/m-p/2013516). If the local approach fails, the vendor-provided x86 redistributable and driver installation may require approved IT assistance. Do not alter WinSxS, system DLLs, or registry policy to force it.

### 8. Restart and check the debugger initialization

From the same PowerShell session in `Setup`:

```powershell
$testStart = Get-Date
Start-Process -FilePath '.\eclipse\cwide.exe' -WorkingDirectory '.\eclipse'
```

After CodeWarrior finishes loading:

```powershell
Get-WinEvent -FilterHashtable @{
    LogName = 'Application'
    ProviderName = 'SideBySide'
    StartTime = $testStart
} -ErrorAction SilentlyContinue |
    Format-List TimeCreated, Id, Message
```

The local copy procedure was reported to appear successful. Confirm that the Debug Database Initialization dialog is gone and inspect the log for new errors. No new SideBySide event is encouraging, but is not by itself proof that all debugger components initialized.

### 9. Create a clean test project (next validation checkpoint)

Use a new project rather than assuming the earlier failed launch configuration has recovered.

1. **File → New → Bareboard Project**; name the project `BDM_Test`.
2. Choose `MC9S08QG8` under **S08 → HCS08Q Family** and leave **Application** selected.
3. Select **P&E USB MultiLink Universal [FX] / USB MultiLink** as the connection.
4. Complete the remaining wizard pages and finish project creation. If asked to migrate to RSE, select Smart Migration without making automatic migration permanent. Confirm whether migration now succeeds.
5. Open **Run → Debug Configurations** to inspect the configuration only. Do **not** launch it, click Debug, or run any target session.
6. Verify there are no database or migration errors before declaring this setup ready for the next stage.

### 10. Where the investigation stands

| Checkpoint | Status |
| --- | --- |
| Extract base IDE and launch without full installer | Observed working |
| Install HCS08/RS08 offline update site | Observed working |
| Recognize MC9S08QG8 and present Multilink connection option | Observed in wizard |
| Identify exact VC90 MFC dependency and matching local file set | Confirmed |
| Application-local runtime copy | Reported successful; detailed restart/log verification pending |
| Create clean project and validate RSE/debug configuration | Pending |
| Enumerate actual Multilink with target disconnected; check driver/model/firmware | Pending |
| Qualify non-destructive debugger connection and scripts on expendable MCU | Pending |
| Read and independently verify unsecured test MCU flash | Pending |
| Integrate documented, qualified read-only backend into this repository | Pending |

The next bench milestone is USB probe enumeration with no target attached. **No physical BDM communication, security-status read, or firmware extraction has been demonstrated by this setup.** A standard CodeWarrior debug/download launch may modify flash. Inspect scripts and configuration and qualify the non-destructive path on expendable hardware first; if an original MCU is secured, stop rather than unsecure it.

No vendor binaries, extracted installer contents, license files, or customer-specific information are needed in this repository. The setup procedure is documentation for user-supplied software. A future automated helper can be added only after these steps are validated and should not install drivers or run target operations implicitly.

## Safety rules for future code

- Default to **offline inspection or probe discovery**, with no target writes.
- No flash erasure, security changes, write registers or RAM, or initialization scripts in the default diagnostic path.
- Keep read-only commands and future destructive commands in different code paths, with explicit opt-in confirmation for any future programming.
- Log debugger version, selected MCU, probe type and operations; avoid uploading customer firmware or dumps.
- A failed read or a 'secured' result must **not** trigger an unsecure/mass-erase fallback.
- All hardware capabilities must be labeled **unverified** until tested on physical devices.

## Useful references

- [NXP MC9S08QG8 datasheet](https://www.nxp.com/docs/en/data-sheet/MC9S08QG8.pdf)
- [NXP CodeWarrior downloads](https://www.nxp.com/design/design-center/software/development-software/codewarrior-development-tools/downloads:CW_DOWNLOADS)
- [USBDM project](https://sourceforge.net/projects/usbdm/)

## License

GPL-2.0-or-later for original and adapted components, matching the USBDM-Pi modernization grant. See [LICENSE.md](LICENSE.md) and [reuse audit](docs/REUSE-AUDIT.md). No proprietary runtime or inherited firmware copied.
