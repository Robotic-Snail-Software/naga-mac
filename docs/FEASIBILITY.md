# Feasibility

Checked 2026-11-24 on macOS 27.2.1 (Apple silicon) with one Naga 2014, firmware response `01 00`. Razer's installers were
unpacked and read, never run.

## Conclusion

An app looks feasible. Settings and button bindings are two separate problems:

- **Settings (DPI, polling rate, lighting)** live on the mouse and are reachable from user space. Reads are verified.
- **Bindings** are not known to live on the mouse. Expect them to be applied by the Mac while the app, or a small login item, runs.

## What Razer's software offers

| File | Finding |
|---|---|
| `Razer_Synapse_Mac_Driver_v1.87.dmg` | Its kernel extension matches PID 64 on all three interfaces, as "Razer Lynette Mouse". x86_64 and i386 only, so it cannot load on this Mac. |
| `RazerSynapseInstaller.pkg` (4.4.25) | Apple silicon, macOS 13+. One bundled header names `0x0040` as `LYNETTE_T2`; no Naga 2014 entry was found in the app archive. Device modules may be downloaded at run time, which was not checked. |
| `RazerSynapseInstaller.exe`, `Web_Razer_Synapse_Installer_v2.25.1028.6.exe` | Windows installers, not unpacked. |

## Button bindings

Through Karabiner-Elements the side buttons are seen as ordinary number keys from a keyboard with the mouse's vendor and product
ID. Options, in the order to try them:

1. **Per-device key mapping** (`UserKeyMapping`, what `hidutil` sets). One key to one key, with no driver. Enough for a 1-9 to
   keypad 1-9 setup. It has to be set again after a replug or restart. Reading the property works; setting it is untested, and
   Karabiner must ignore the mouse for a fair test because it takes the device over.
2. **Mapping plus an event tap**, for combinations and macros: map each button to an otherwise unused key, then translate that
   key. Needs Accessibility permission. Some games may treat synthetic events differently.
3. **Driver mode** (`00/04`). The second interface declares vendor input reports 4 and 5, which may carry the buttons in this
   mode. Untested. It changes mouse state, so it needs a tested way back.
4. **Firmware remapping.** The protocol reference lists remap commands only for keyboards. Elsewhere, a developer's guessed
   writes to a DeathAdder V2 disabled a button. Not worth guessing at.

## Not yet known

- Whether the mouse accepts writes, and whether settings survive a power cycle
- Which interface carries which button
- Whether option 1 works on this macOS version without elevated rights
- What buttons 10-12, the wheel tilt and the DPI buttons send

## Next steps

1. With the owner's go-ahead, test option 1 on one button with Karabiner ignoring the mouse, then undo it.
2. With the owner's go-ahead, write the current DPI back unchanged, then change it, read it back and restore it.
3. If both work, start a Swift package with a device library, a command line tool and the app.
