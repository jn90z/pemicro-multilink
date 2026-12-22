# P&E Multilink backend qualification

## Decision

The P&E and USBDM host protocols are not interchangeable. This repository currently supports **host inspection only**. It does not load a P&E library, run CodeWarrior, issue USB transfers or communicate with the target.

| Route | Evidence | Decision |
| --- | --- | --- |
| NXP CodeWarrior MCU debugger | An [NXP community support answer](https://community.nxp.com/t5/CodeWarrior-for-MCU/Read-image-from-device/m-p/385991) documents an S08 memory export route in CodeWarrior 10.5 using a P&E Multilink. | First investigate a legal local installation supporting the exact probe revision. Verify no auto-download, erase, unsecure or recovery. |
| P&E UNITHCS08 | [P&E UNIT libraries](https://www.pemicro.com/products/product_viewDetails.cfm?product_id=15320183) lists a commercial HCS08 debug API for custom Multilink applications, limited binary distribution terms; [P&E staff](https://www.pemicro.com/forums/forum_topic.cfm?forum_id=10&forum_topic_id=5749) says UNIT is not designed for flash programming. | Evaluate only if licensed access to the documented API is available. Do not assume DLLs shipped with a free IDE are freely callable/redistributable. |
| P&E PROGHCS08 | [Vendor product](https://www.pemicro.com/products/product_viewDetails.cfm?product_id=15320181) | Commercial option, not required for offline tools. Do not buy until free debugger route is evaluated. |
| Native open-source Multilink host protocol | No verified implementation or documented API established in this audit. | No guessed exports, raw USB experiments or flash access. |
| USBDM-Pi | Separate adapter/project with its own transport. | Retain as independent comparison; not a P&E USB driver. |

Use [official CodeWarrior downloads](https://www.nxp.com/design/design-center/software/development-software/codewarrior-development-tools/downloads:CW_DOWNLOADS). A copied installation is not guaranteed portable; driver installation may require IT. Keep licensed software outside the checkout.

## Next hardware qualification gates

1. With target disconnected, photograph or record exact probe model/revision (and USB driver/version) locally. Run `tools/Inspect-Host.ps1 -Json`. A P&E USB VID match (1357, see [P&E driver discussion](https://www.pemicro.com/forums/forum_topic.cfm?forum_id=8&forum_topic_id=9019)) is only a candidate.
2. Select the installed/extracted CodeWarrior directory and inspect candidate EXE/DLL paths, architecture, hashes and signatures. Verify original source, dependency closure, API/version and licensing separately; metadata is not ABI validation. Do not run a guessed vendor API.
3. Review actual target package and probe manual. [NXP QG8/QG4 datasheet](https://www.nxp.com/docs/en/data-sheet/MC9S08QG8.pdf), Figure 2-2: TSSOP-16 pins 1 RESET (alternate function), 2 BKGD/MS, 3 VDD, 4 VSS. [P&E Universal/FX Port C](https://www.pemicro.com/manuals/MultilinkUniversalTechnicalSummary/debug_headers/) uses pins 1 BKGD, 2 GND, 4 RESET, 6 TVCC. Verify exact probe revision before wiring. For the QG8, external RESET cannot enter BDM special mode by itself; follow the official startup procedure. Use regulated 3.3 V external power, close bypass capacitor and a current-limited supply; confirm voltage-sense behavior and ensure no conflicting probe-supplied power. No original boards attached.
4. Prove supported attach behavior using a replaceable test device. Confirm that no debugger initialization, automatic image download, erase, recovery or security changes are performed on connection. Debugging may halt or reset the MCU; make that explicit. Record exact driver, debugger settings and observations.
5. Validate live security observations against known unsecured/secured expendable devices, transport interruption and invalid responses. If secured or unknown: stop. No implicit recovery. Confirm actual QG8 variant independently of family ID.
6. Only after qualification, implement a narrow version-pinned read-only backend. It must enforce the same read gate before each chunk, bound ranges and lengths, stop on any failure, and repeat security pre/post-read. Require matching complete, independently acquired images compared with a known reference on test chips. Keep outputs local. An offline match is not proof of live readout.

No target testing has been performed in this repository at this stage; physical results from USBDM-Pi do not qualify P&E.
