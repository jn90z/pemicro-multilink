# USBDM-Pi migration audit

Read-only source snapshot: [jn90z/USBDM-Pi @ 2d0e70ccf80c570d880ade0d4fda39e1c92e144f](https://github.com/jn90z/USBDM-Pi/tree/2d0e70ccf80c570d880ade0d4fda39e1c92e144f). No submodule, shared checkout, remote fetch at runtime, dependency on Pi artifacts, or changes to the Pi project.

| Source | Decision |
| --- | --- |
| `gui/USBDM-Pi.ps1` image normalization, hashing, QG8 classifier, PE parsing | Adapted into `src/Hcs08.Core.psm1`; hashes and PE bounds retained; strict input types, image length/range/metadata checks and uniform-file rejection strengthened. |
| `security_qg8.h`, `tests/test_security_qg8.c`, `docs/SECURITY-DETECTION.md` | Behavior/reference only; all 256 FOPT values tested against the same expected classifications. Not importing C or compiling against Pico headers. |
| `tests/test_preservation_gate.py` | Adapt negative cases (secured, invalid/unknown, stale authorization). The Pico C dispatcher and firmware-level gate are **not** present in a Multilink. The host policy is not a substitute for qualifying a real P&E API. |
| `tools/Inspect-Runtime.ps1` | Adapted offline PE/hash/signature metadata inspector for user-selected DLL/EXE directories. |
| `gui/USBDM-Pi.ps1` WinForms layout approach | Reimplemented as an offline diagnostic UI. No native attachment, auto-reset, upload/program or GP15 actions migrated. |
| `tools/Get-VendorRuntime.ps1`, `Test-NativeRuntime.ps1`, `vendor-runtime-manifest.json` | Excluded. Those exact installer hashes, native exports and ABI checks describe USBDM, not P&E. |
| `bdm*.pio`, `bdm.c`, `cmd_proc.c`, `usbdm.c`, `usb_descriptors.c`, `probe_diag.c`, other Pico firmware/build files | Excluded. They target RP2040 and a different USB protocol. |

## License and lineage

The source repository's [LICENSE.md](https://github.com/jn90z/USBDM-Pi/blob/2d0e70ccf80c570d880ade0d4fda39e1c92e144f/LICENSE.md) licenses independently authored modernization work under GPL-2.0-or-later, while explicitly reserving unresolved inherited-firmware rights. The selected GUI, security helper and runtime tools first appear in the modernization import, not the inherited firmware tree, according to their source histories. Carry forward attribution and the same license; do not relicense imported work to MIT. No upstream third-party firmware or runtime binaries are included. See [LICENSE.md](../LICENSE.md). This is a targeted migration audit, not a complete license audit of USBDM-Pi.

## Compatibility boundaries

- Nothing is downloaded from or writes to USBDM-Pi at runtime.
- A pure classifier does not contact hardware and cannot independently distinguish QG8 from QG4. It is not a live security result. Preserve transport errors, independently confirm variant, and require two successful consistent samples before future flash reads.
- The new strict S-record parser accepts complete single-type S1, S2 or S3 images with a matching termination; verifies optional count/header; rejects incomplete, overlapping, malformed, out-of-range or uniform files. BIN is exactly 8192 bytes. Files may have different record layouts but compare normalized bytes.
- Existing image files do not establish the MCU is unlocked, readable or actually backed up. Live status is UNKNOWN until a qualified backend makes observations.
- Host candidate inventory is not proof of USB communication. No executable or vendor DLL is launched or loaded. P&E backend exposes no attach/read/write APIs.

## Testing

`tests/Test-Core.ps1` exercises synthetic samples, policy rejection, offline image comparisons, PE bounds and Windows inventory. `tests/Test-OfflineBoundary.ps1` parses all application scripts, rejects known incompatible/native/programming operations, and initializes the GUI modules without opening its window. CI runs both tests on Windows PowerShell 5.1 and PowerShell 7. Structural checks are not a security sandbox and cannot qualify a physical connection.
