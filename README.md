*English | [Portugues](README.pt-BR.md)*

# LineageOS 18.1 (GSI) on the Realme C21: notes and fixes

Notes from installing a LineageOS 18.1 GSI (Android 11) on the **Realme C21 (RMX3201,
MediaTek MT6765 / Helio G35)** and fixing the features that did not work out of the box: a
boot loop into recovery after formatting, NFC, wired-headset detection and adb authentication.

The main value of this repository is in the **fixes** (the Magisk modules and scripts under
`modulos/` and `scripts/`) and in the diagnosis of each problem. The ROM-installation part is
kept short and points to the official tools.

Everything was done on a single device, in November 2026, on a Windows PC. Where something was
not tested or could not be confirmed, the text says so.

## Warnings

- Replacing a device''s system requires unlocking the bootloader, which **erases all data** and
  voids the warranty. Back up first, at your own risk.
- This guide assumes a device whose owner has already unlocked the bootloader. The unlock
  mechanics are not the topic here; use the mtkclient documentation for that.
- With an unlocked bootloader and root, banking and wallet apps may refuse to run, and Google
  Wallet is not expected to work.
- Make the partition backups **before** changing anything. They are the way back.

## What works in the end

| Item | Status |
|---|---|
| Boot, setup wizard, PIN and fingerprint lock | Works |
| Wi-Fi, Bluetooth, mobile data (LTE), calls (audio, mic, speakerphone) | Works |
| Camera (photo and video), GPS, sensors | Works |
| NFC | Works with the `oplus_nfc_config` module |
| Wired headset | Works with alternate detection enabled |
| Screen brightness (readable in sunlight, extra dim at night) | Works with the backlight scale option and the `brilho_minimo_extra` module |
| Data encryption (FBE) | Active |
| WhatsApp without Google services, restoring the local backup | Works |
| Wallet (Mercado Pago) as default NFC payment app | Login and setup work; a real tap at a terminal was not tested |
| Face verification in apps using FaceTec (Mercado Pago) | **Does not work**: "could not see your face", although the front camera works in other apps. It worked on the stock ROM. No fix found |

Not tested: SMS, FM radio, hotspot, screen mirroring.

## Tools and files

| Item | Where |
|---|---|
| Python 3 (we used 3.12) | python.org or Microsoft Store |
| mtkclient | <https://github.com/bkerler/mtkclient> (download the repo; `pip install mtkclient` **does not exist**) |
| Android platform-tools (`adb`, `fastboot`) | <https://developer.android.com/tools/releases/platform-tools> |
| 7-Zip | <https://www.7-zip.org> |
| LineageOS 18.1 GSI | <https://sourceforge.net/projects/andyyan-gsi/files/lineage-18.x/> |
| Magisk (APK) | <https://github.com/topjohnwu/Magisk/releases> |

About the GSI: we used `lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz`, AndyYan''s final
18.1 build (January 2024). The variant is `arm64` (64-bit), `b` (system-as-root, which this
device uses), `v` (no Google apps), `S` (with phh superuser); for the 18.1 series only the "S"
variant exists. The project publishes no checksums; the SHA-256 of the `.xz` we downloaded was
`EE126763EE3A03518D829C9AE08204A535342C062936B3124BD0E93E623FF941`. We used Magisk 31.1.

## Installation overview

The path that worked, in order:

1. Set up mtkclient and USB access to the chip''s BROM mode (below).
2. Back up the partitions with mtkclient in BROM.
3. Unlock the bootloader with mtkclient (see the project''s documentation).
4. Flash the GSI to the `system` partition via fastbootd.
5. Erase data from BROM (not from recovery - see Problem 1).
6. Install Magisk and apply the fixes in this repository.

### USB access in BROM (Windows)

This was the hardest part. The combination that worked:

1. Keep the device on the original MediaTek serial driver (it shows under "Ports (COM & LPT)").
2. Install **UsbDk** (<https://github.com/daynix/UsbDk/releases>) and reboot the PC.
3. Use mtkclient without modifying its code.

What does **not** work and costs hours: swapping the driver with Zadig (WinUSB or libusbK) on
the BROM device. With WinUSB, mtkclient keeps repeating `USB enumeration error: Operation not
supported`. If you already swapped it, remove the Zadig driver (`pnputil /enum-devices
/connected` to find it and `pnputil /remove-device "<ID>"` in an elevated terminal) before
installing UsbDk.

We did not confirm where this PC''s MediaTek serial driver came from, nor whether the Winfsp
mentioned in the mtkclient documentation is needed (we did not install it).

### Entering BROM

There is no `adb` command for BROM; it is done with the buttons.

1. **Run the mtkclient command first.** It waits for the device.
2. With the device **off**, hold **Volume Up + Volume Down together** and plug in the cable at
   **nearly the same instant**. The smaller the gap between pressing and plugging, the better.
   (This minimal-gap tip is what made the connection reliable for us.)
3. The screen stays black; that is BROM, not a failure.
4. When the terminal detects the device, you can release the buttons.

If the PC does not grab the device within a few seconds, it continues to a normal boot; power
off and try again. `Status error: Wrong magic` with cascading errors is a timing failure, not
a command error: power off, unplug and retry (two to four tries is normal).

### Backups (do this before any change)

With mtkclient in BROM, read and keep `boot`, `vbmeta`, `recovery` and `super`. `super` holds
the whole system (7,918,845,952 bytes on this device) and takes several minutes; check the
exact size, since an interrupted read produces a smaller, useless file. This device uses
dynamic partitions: `system`, `vendor`, `product` and `odm` live inside `super`, so there is no
standalone `system` partition.

### Flashing the GSI and erasing data

`system` is flashed via fastbootd (the fastboot that runs inside recovery):

```
adb reboot fastboot
fastboot getvar is-userspace      # should answer: yes
fastboot flash system lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img
```

The partition resizes itself; the flash took about two minutes. Then erase data from BROM (see
Problem 1 for why) and power on; the first boot takes longer because Android recreates the
filesystem.

Notes: the screen may show `fastboot_unlock_verify fail`; for us it was only a warning and
fastboot worked (sometimes only on a second try). After a reboot, the PC usually sees the
device again only after you unplug and replug the cable.
## Magisk (root)

1. Install the Magisk APK and copy the backup `boot.img` to the device.
2. In the app: Install > Select and Patch a File > pick `boot.img`. The result lands in the
   Download folder as `magisk_patched-*.img`.
3. Copy that file to the PC and flash it to the `boot` partition via BROM.
4. For root to reach `adb shell`, the Magisk app prompts for the lock-screen credential;
   without a PIN set, the prompt fails silently.

**After erasing data**, Magisk stays in `boot` but will not load modules until you reinstall
the APK, open the app and accept "Requires Additional Setup". It reboots on its own.

**Leave Zygisk off.** None of the fixes here need it. With Zygisk on, some apps with built-in
anti-tamper protection close themselves right on launch: iFood did, with an obfuscated
`TerminateException$...` in the log, and opened again as soon as Zygisk was turned off. The
same apps ran fine with plain Magisk root.

## Fixes

The modules are under `modulos/` (ready-made zip and source). Install via the Magisk app:
Modules > Install from storage, then reboot. The scripts are under `scripts/` and run as root
on the device, for example:

```
adb push scripts/fone_deteccao_alternativa.sh /data/local/tmp/
adb shell su -c "sh /data/local/tmp/fone_deteccao_alternativa.sh"
adb reboot
```

### Problem 1: after formatting, only the logo shows and it returns to recovery

**Symptom:** with the GSI flashed, after "Format data" in the Realme recovery, the device shows
the logo for a few seconds, no boot animation, and returns to recovery. It happens with any
GSI and looks like a ROM incompatibility, but it is not.

**Cause:** the Realme recovery''s "Format data" is a "Format data with backup". It saves
`/data/app` (with a `packages.xml`) and other folders, formats, and **restores** them onto the
fresh partition. The Realme system expects this; stock Android needs to apply file-based
encryption to an empty `/data/app`, finds it populated, fails, and asks for recovery with
`--reason=set_policy_failed:/data/app`.

**Fix:** do not use "Wipe data" or "Format data" in recovery. Erase the data partition from
BROM, with the device off and in BROM, using mtkclient''s erase `userdata` command. Android
recreates the filesystem on the first boot.

**Evidence:** `evidencias/recovery_motivo_trecho.txt` and `evidencias/recovery_format_data_trecho.txt`.
To find why a boot falls into recovery, read the `cache` partition with mtkclient, open the
image with 7-Zip and look for `reason` in `recovery/last_log`.

### Problem 2: NFC greyed out, will not turn on

**Symptom:** NFC appears in settings but greyed out. The `com.android.nfc` app crash-loops with
`Check failed: config_path != ""`.

**Cause:** the Realme NFC driver works; what is missing is the config file where stock Android
looks. Realme keeps per-model configs in `/odm/etc/nfc/` and its service copies the right one
to `/data/vendor/nfc/libnfc-nci.conf`. AOSP only looks in `/odm/etc`, `/vendor/etc`,
`/product/etc` and `/system/etc`.

**Fix:** the `oplus_nfc_config` module. On install it copies the device''s own config to
`/system/etc/libnfc-nci.conf`. No manufacturer file ships inside the module.

- The NFC app starts only after the first screen unlock following boot.
- Check: `adb shell dumpsys nfc` should show `mState=on`.
- It should work on other OPPO/Realme devices with the same layout; only tested on the C21
  (project `20701`, per `getprop ro.boot.prjname`).

**Evidence:** `evidencias/nfc_crash_trecho.txt`.

### Problem 3: wired headset not detected

**Symptom:** with the headset plugged in, sound stays on the speaker.

**Cause:** the kernel reports the jack through an input device (`mt63xx-accdet Headset`), but the
ROM is configured to expect it through the old method, which does not exist on this kernel
(`config_useDevInputEventForAudioJack` is `false`).

**Fix:** enable phh''s alternate headset detection, which activates an overlay already included
in the ROM. The `scripts/fone_deteccao_alternativa.sh` script writes the option into the Phh
Treble Settings app preferences and sets `persist.sys.overlay.devinputjack=true`. Reboot
afterward. The same option exists in the Phh Treble Settings screen.

Check: `adb shell cmd overlay lookup android android:bool/config_useDevInputEventForAudioJack`
should answer `true`.

### Problem 4: adb does not ask for authorization

**Symptom:** the build ships with `ro.adb.secure=0`. Any PC connected by cable uses `adb`
without the device asking anything. With root granted to "Shell" in Magisk, or with "Rooted
debugging" on, that means root for any PC.

**Fix:** the `adb_secure` module, which sets `ro.adb.secure=1` at boot. On the next connection
the device shows "Allow USB debugging?".

Other security notes:

- **Do not enable "Remote debugging" in Phh Treble Settings.** It puts `adb` on network port
  5555 and opens a reverse SSH tunnel to an external server. If you turned it on by accident,
  `scripts/desligar_acesso_remoto_phh.sh` undoes it.
- With `adb root` active, `adbd` listens on TCP port 5037 on all interfaces; it goes away with
  `adb unroot`.
- Turn USB debugging off when not in use.

### Problem 5: screen too dark, unreadable in sunlight

**Symptom:** at maximum brightness the screen is much dimmer than on the stock system and
unreadable outdoors.

**Cause:** this panel's backlight takes values from 0 to 4095
(`/sys/class/leds/lcd-backlight/max_brightness`), but the GSI writes Android's brightness
(0-255) to it unchanged. With the slider at maximum the backlight received 255, about 6% of
its range.

**Fix:** enable phh's backlight scale option, which converts Android's value to the panel's
full range. The `scripts/brilho_escala_cheia.sh` script writes the option into the Phh Treble
Settings app preferences and sets `persist.sys.phh.backlight.scale=1`. It took effect
immediately here; reboot anyway so it sticks.

Check (as root): with the slider at maximum,
`cat /sys/class/leds/lcd-backlight/brightness` should show `4095`.

#### Extra dim (below the slider's minimum)

With the full scale, the slider's minimum maps to 16 out of 4095, which can still be too bright
in the dark. Android 11 has no native "extra dim" (it arrived in Android 12), so the
`brilho_minimo_extra` module adds one: when the system writes the slider's lowest value to the
backlight, the module replaces it with 4. Move the slider up and the system's own values apply
again. Nothing is drawn over the screen, so apps that block overlays are not affected.

- Requires the backlight scale option above.
- It reacts to the system's writes (busybox `inotifyd`), with no polling loop. In `ps` it shows
  up as `busybox`.
- To change the level, edit `EXTRA=4` in `service.sh` and reinstall. We tried 8 and 4; 4 was
  readable in the dark with no flicker on this panel. Very low values can flicker on some LCDs.
- Check (as root): slider in the middle gives a mid value (1927 here); slider at minimum gives `4`.

### General rule: Phh Treble Settings options

The Phh Treble Settings app re-applies its own preferences at every boot. Setting only the
system property (`setprop persist.sys.phh...`) works immediately and is lost on reboot. Change
it through the app screen or its preferences, as the scripts here do.

## Using it without Google services

The `v` variant has no Google apps. What worked for us:

- **Play Store apps:** Aurora Store (from F-Droid) in an anonymous session, no Google account.
  Mercado Pago and iFood were installed this way.
- **WhatsApp with your old chats:** install the APK from whatsapp.com **without opening it**,
  copy your local backup folders (`Databases`, `Backups`, `Media`) to
  `/sdcard/Android/media/com.whatsapp/WhatsApp/`, then open it, verify the **same number** and
  allow file access. It offers "Restore" only on this first setup; if you had set a password
  for encrypted backups, you will need it. For notifications with the screen off, exempt it from
  battery optimization (`adb shell dumpsys deviceidle whitelist +com.whatsapp`, or in the app's
  battery settings); with that, messages arrived normally with the phone idle and unplugged.
- **GPS:** works by satellite (first fix in 11 s and about 2 m accuracy outdoors). Without
  Google there is no network-based location, so indoors and in apps that only want a rough
  location it can take longer.
- **Passkeys:** on Android 11 they depend on Google Play services, so they are not available
  without GApps. Not tested with GApps.

## Performance

What we measured, in portrait, with repeatable scripts (`medicao/`):

- **Light apps** (Settings): 99.6% to 99.8% of frames within the 60 fps budget, with CPU and
  GPU to spare.
- **Heavy apps** (a food-delivery app with an image-heavy feed): about 40 frames per second,
  with the fast cores pinned at 2.3 GHz. The bottleneck is the app''s own processing; it is not
  storage, GPU or governor.
- **Touch:** the panel reports at 120 Hz but drops samples mid-swipe. With the panel''s game
  mode on, they fell from 67 to 13 over 16 seconds of scrolling (one capture each).

What helped and is worth applying:

| Tweak | How | Measured result |
|---|---|---|
| Touch game mode | `scripts/toque_modo_jogo.sh` | fewer dropped touch samples |
| Fully compile installed apps | `scripts/compilar_apps.sh` | heavy app opens in 4.5 s instead of 6.0 s; stutter peaks of 85-93 ms instead of 121-150 ms |
| New installs compiled upfront | `perf_ajustes_v1.0.zip` module | keeps the item above |
| Animations at 0.5x | Developer options | feel only |

What gave **no** measurable gain: the `performance` governor, a foreground-app load floor, a
GPU frequency floor and a larger disk read-ahead. The MediaTek power layer already drives the
CPU to maximum on app launch.

**Vulkan for the UI does not work on this device.** With `debug.hwui.renderer=skiavk` apps
crash seconds after opening, failing in `SkiaVulkanPipeline::draw`. (This is about Android''s UI
renderer; games choose OpenGL or Vulkan on their own.)

Notes for anyone measuring: the launcher is always portrait but apps rotate - check the
orientation inside the app; do not use `monkey` to launch apps in scripts, as it changes the
rotation; the GPU floor in `/sys/kernel/ged/hal/custom_boost_gpu_freq` is an index (0 = 680 MHz,
1 = 500, 2 = 400).

## Rolling back

- **To the stock system:** in BROM, flash the backup `super.img` back, and the original
  `boot.img` to remove Magisk. We did not test a full restore.
- **Undo a module:** disable it in the Magisk app and reboot. Holding Volume Down during boot
  starts Magisk in safe mode, with modules off.
- **Stuck on the lock screen:** `adb shell locksettings clear --old <PIN>` removes the password.

## Appendix: older build with the broken lock screen

Before this build we used a `LineageOS-18.1-arm64-ab-Vanilla` image from December 2020
(`18.1-20201213-UNOFFICIAL-Version-Igor~s@4PDA`). **We do not recommend it.** It declares the
Lineage features but was built without its SELinux policy, and the Lineage system services do
not come up.

The most visible effect: with a PIN, pattern or password, the lock screen works only on the
first unlock after boot; afterward, a black unresponsive screen, a ghost clock over the apps,
or the device does not lock at all. Every time the screen turns off, SystemUI queries the
`profile` service, which does not exist, and aborts the lock half-way
(`evidencias/bloqueio_tela_trecho.txt`). The setup wizard also crashes on the "Update recovery"
screen.

If you are stuck on that image, the `lineage_services_sepolicy_v1.0.zip` module allows the
services to register at boot and fixes the lock; the rule is broader than Lineage''s official
policy. The right path is to switch builds. How to spot a bad build:
`adb shell service list | findstr profile` - on a healthy build the `profile` service appears.

## Credits

- mtkclient, by bkerler: <https://github.com/bkerler/mtkclient>
- LineageOS GSIs, by AndyYan: <https://sourceforge.net/projects/andyyan-gsi/>
- Magisk, by topjohnwu: <https://github.com/topjohnwu/Magisk>
- Treble project / Phh: <https://github.com/phhusson/treble_experimentations>

This repository is not affiliated with Realme, LineageOS or the projects above.

## License

MIT (see the `LICENSE` file). The scripts and modules in this repository may be used and
adapted freely. The third-party tools referenced each have their own license.