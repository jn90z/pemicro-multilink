# P&E Multilink + MC9S08QG8

A documentation-first, **firmware-preserving** investigation of using an existing P&E USB Multilink to communicate with the NXP/Freescale **MC9S08QG8** through background debug mode (BDM). The repository will explore supported CodeWarrior debugger workflows and independently licensed open-source options. This project is **not** a working programmer yet.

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

## Current milestones

- [x] Initialize repository and document project constraints.
- [ ] Confirm exact Multilink model/revision and HCS08 BDM header orientation from its manual.
- [ ] Verify **MC9S08QG8CDTE package pinout** from official NXP device documentation before wiring.
- [ ] Build a powered breakout or TSSOP-16 test socket with a close 100 nF VDD/VSS bypass capacitor.
- [ ] Verify the chosen supply voltage, MCU absolute maximum ratings and Multilink target-voltage compatibility.
- [ ] Detect P&E programmer and installed driver on Windows **without modifying target hardware**.
- [ ] Test target connection using an expendable programmed device.
- [ ] Verify debugger scripts have no automatic erase, unsecure or download actions.
- [ ] Validate read-only device identification and security detection.
- [ ] Validate RAM/register reads on test firmware.
- [ ] Validate flash read/export from an **unsecured** test MCU and compare checksums.
- [ ] Document supported CodeWarrior versions, any required installed drivers, and licensing boundaries.
- [ ] Optional: add automated tests and a read-only diagnostic GUI.
- [ ] Optional, separate stage: explicit opt-in programming of replaceable blank devices.

## Minimal bare-chip test setup

The MCU needs an external, regulated power supply. **USB power on the Multilink is not proof that the target is powered.** Use a known-good bench regulator or current-limited supply and connect a common ground. A 100 nF ceramic capacitor should sit close to the MCU power pins. Use a correctly pitched breakout/socket rather than bending fragile TSSOP leads, and check for shorts before powering on.

Signals to verify from the **specific MCU package pinout and specific Multilink model manual**:

| MCU signal | Purpose |
| --- | --- |
| VDD | Regulated target supply and voltage reference for the debugger |
| VSS | Target ground, tied to debugger ground |
| BKGD/MS | HCS08 background debug serial signal |
| RESET | Reset control for dependable debug entry |

**Do not rely on an unverified wiring drawing.** Check pin 1 orientation of the package and the keyed debug connector. No 12 V should ever be applied directly to the bare MCU. Other I/O can remain unconnected for an initial basic BDM experiment, subject to the datasheet.

Factory-erased flash does **not** necessarily mean the MCU is unsecured: check the security byte behavior described in the reference manual. Never choose an 'unsecure' prompt on a device whose original firmware must be preserved.

## Portable CodeWarrior investigation

A copied CodeWarrior installation is **experimental, not a supported portable distribution**. Installed USB drivers, registry settings, license terms, compatible P&E Multilink generation and debugger modules may still be required. Do not redistribute vendor IDE files, libraries, drivers, or license files in this repository. Use official downloads and retain original licenses.

Test candidate routes in order:

1. An official, installed CodeWarrior edition that supports **HCS08 + the exact Multilink model**.
2. Its standalone debugger (such as HIWAVE for Classic editions), if present and permitted.
3. A documented portable-on-the-same-PC copy only after verifying dependencies and licensing.
4. A separately built, open-source USBDM-compatible target adapter (e.g., a Pico project), not assumed to control a P&E Multilink.

Record exact build/version numbers and any dialogs observed before claiming a feature works.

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

No license selected yet. The repository currently contains original documentation only. Any future code should use a deliberate open-source license after reviewing external dependencies; vendor binaries must not be committed.
