# Feasibility

Checked 2026-11-24 on macOS 27.2.1 (Apple silicon) with one Naga 2014, firmware response `01 00`. Razer's installers were
unpacked and read, never run.

## Conclusion

An app looks feasible. Settings and button bindings are two separate problems:

- **Settings (DPI, polling rate, lighting)** live on the mouse and are reachable from user space. Reads and a DPI write are verified.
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

1. **Per-device key mapping** (`UserKeyMapping`, what `hidutil` sets). One key to one key, with no driver. Tested 2026-11-24 with
   Karabiner ignoring the mouse: mapping `1` to `z` changed the Naga's button 1 and left its button 2 and the normal keyboard
   alone. No root needed. It needs Input Monitoring: without it the property is stored and reads back, but has no effect, and
   WindowServer logs "Insufficient permissions to remap alphanumeric keys or special characters". Only a press shows the
   difference, so an app must check the permission itself. Keeping the mapping across a replug or restart is untested.
2. **Mapping plus an event tap**, for combinations and macros: map each button to an otherwise unused key, then translate that
   key. Needs Accessibility permission. Some games may treat synthetic events differently.
3. **Driver mode** (`00/04`). The second interface declares vendor input reports 4 and 5, which may carry the buttons in this
   mode. Untested. It changes mouse state, so it needs a tested way back.
4. **Firmware remapping.** The protocol reference lists remap commands only for keyboards. Elsewhere, a developer's guessed
   writes to a DeathAdder V2 disabled a button. Not worth guessing at.

## DPI write test

On 2026-11-24 the mouse accepted its current DPI written back, then 1600, then 1800 again. Each was read back correctly. No
other setter has been sent.

## App test

On 2026-11-24 the app mapped 1-9 to keypad 1-9 with Karabiner ignoring the mouse. A focused test window received keypad 1-9, then
`0`, `-`, `=` from buttons 10-12. Without a mapping the twelve buttons type `1234567890-=`. Karabiner-EventViewer still showed `1`-`9`
while the mapping was active, so do not use it to check a mapping.

macOS ties the Input Monitoring grant of an ad hoc build to that build's code hash. After a rebuild the entry can look on and not apply.
A build signed with an Apple Development certificate kept its grant through a rebuild.

After a replug with the app open, macOS gave the mouse new registry IDs and the app set the mapping again. The mapping also stayed
set on the mouse's keyboard interfaces after the app was stopped.

## Not yet known

- Whether mappings survive sleep, and whether open at login restores them after a restart
- Whether games accept them
- Whether DPI survives a power cycle
- Which interface carries which button, and what the wheel tilt and DPI buttons send
- Whether polling rate and lighting writes work

## Next steps

1. Test sleep, restart and open at login.
2. Add polling rate and lighting, each with a read-back check.
3. Key combinations and per-app profiles.
