# GPON drivers (experimental)

**Nothing here has run on this router.** The drivers are optional. The normal build does not use
`patches/gpon`, so it does not change.

## Contents

| File | What |
|---|---|
| `980-01`, `980-02` | xPON PHY driver: the unchanged import, then the changes for the EN7523 |
| `980-03`, `980-04` | optical front end with the EN7571, same way |
| `980-05`, `980-06` | xPON core, OAM (EPON) and OMCI agent, same way |
| `980-07` | hooks in `airoha_eth` for the MAC |
| `980-08`, `980-09` | **prototype**: MAC driver with PLOAM, the import and the changes |
| `dt/en7523-gpon.dtsi` | device tree nodes of the SoC, all disabled; its header names what the board has to add |
| `dt/en7523-ax3000-gpon-test.dtsi` | listen-only test on this router: GPIO16, GPIO21, EN7571, place of the calibration |
| `gpon/gpon-serial.sh` | reads `GponSN` from the vendor's `factory_conf`, read-only |
| `gpon/config` | kernel symbols |
| `gpon/modules.mk` | kernel module packages |

The imports come from [Sirherobrine23/airoha_kernel](https://github.com/Sirherobrine23/airoha_kernel),
commit `be17661b`, by Matheus Sampaio Queiroga and the authors named in the files. The changes come from
the ports to the vGP-42X6V1 and the GW040-NS. Everything is GPL-2.0, see the SPDX line of each file.

## What 980-07 changes

Only what the MAC driver calls: register the link, enable the datapath and the T-CONT channels, GEM port to
service table, OMCI in both directions, schedule of the queues. All of it needs a GDM2 node with
`airoha,xpon-managed`. Without that node the setup of the frame engine and of the QDMA is the old one.

It does not touch the flow table, the PPE, the NPU, the buffer sizes, LRO or the offload features of the
other ports. The compiled code of `airoha_ppe.o` and `airoha_npu.o` is the same, instruction by instruction,
with and without `patches/gpon`. NAT offload between the PON and the LAN is refused, because a flow entry
would need a GEM port; those frames go through the CPU.

An earlier version of this patch changed the flow table entries from 80 to 64 bytes for every SoC. That is gone.

## Build

After step 3 of [BUILD.md](BUILD.md):

```bash
cp $REPO/dt/en7523-gpon.dtsi target/linux/airoha/dts/
cp $REPO/patches/gpon/*.patch target/linux/airoha/patches-6.18/
cat $REPO/gpon/config >> target/linux/airoha/en7523/config-6.18
cat $REPO/gpon/modules.mk >> target/linux/airoha/modules.mk
```

Then select the packages under *Kernel modules*, *Other modules*.

## This router

| What | Value | From | Confirmed |
|---|---|---|---|
| `TX_DISABLE` | GPIO16, high is off | vendor LED configuration; same on two other boards | no |
| transmitter supply | GPIO21, assumed high is on | vendor LED configuration, the name only | no |
| optical chip | EN7571, I2C address 0x70 | vendor modules; address from two other boards | no |
| laser calibration | `reservearea` + 0x140477, 512 bytes | magic word at 0x14050b, that is 0x94 after the start, where the driver looks for it | place yes |
| GPON serial number | `ptdata`, UBI, `factory_conf`, `GponSN` | found by the owner | yes |
| PMA oscillators | unknown | | no |

The magic word says which chip the calibration is for: `0x07050701` is GPON and EN7571. The driver compares
it and keeps the laser off if it does not fit.

## Before anything runs

A wrong setup can switch the laser on. It can harm eyes, and on a live line it disturbs every other
customer on the same fibre. Without a device tree node none of the drivers does
anything, and the MAC only listens unless it is loaded with `gpon_listen_only=0`. Do not add
one before these are known for the board:

* the GPIO of `TX_DISABLE`. The PHY driver refuses to start without it;
* the optical chip. Only the EN7571 is enabled here;
* where the vendor firmware keeps the laser calibration. Without it the driver keeps the laser off;
* whether the vendor firmware programs the PMA oscillators (`airoha,pma-ncpo`). One board needs that,
  another one must not have it.

Never publish the calibration, the GPON serial number or a copy of the flash.

## First test on this router

Add the nodes of the board, on top of the build steps above:

```bash
cp $REPO/dt/en7523-ax3000-gpon-test.dtsi target/linux/airoha/dts/
printf '#include "en7523-gpon.dtsi"\n#include "en7523-ax3000-gpon-test.dtsi"\n' >> target/linux/airoha/dts/en7523-ax3000-router.dts
```

Select `kmod-airoha-xpon`, `kmod-airoha-lddla`, `kmod-phy-airoha-xpon` and `kmod-i2c-mt7621`. Boot the initramfs
from RAM, nothing is written to flash. **No fibre for steps 1 and 2.**

1. Before the driver: measure GPIO16 and the supply behind GPIO21, or at least put a power meter on the
   connector, from power-on until a minute after the boot. Expected: no light at any time.
2. Load the modules by hand, on the serial console. `modprobe` also loads what they need, `insmod` does not:

   ```
   modprobe i2c-mt7621; modprobe airoha_lddla; modprobe airoha-xpon
   ```

   Without `gpon_listen_only=0` the MAC keeps `TX_DISABLE` high. Keep `dmesg | grep -iE 'xpon|en757|gpon'`.
   Expected without a fibre: `state=0` or `state=2`, `los=1`, a calibration of kind EN7571. Meter: no light.
3. Only then the fibre: `state=6`, "xPON PHY ready", and `gpon_ploam_rx` of the `xmac` device counts up.
   If it stays in 0 or 2 with light on the fibre, load the PHY again with the oscillator setup:

   ```
   rmmod airoha-xpon; rmmod phy-airoha-xpon
   insmod phy-airoha-xpon en7523_pma_ncpo=1; modprobe airoha-xpon
   ```

If the log says "calibration load failed", the place or the kind of the calibration is wrong. The driver then
neither sends nor receives.

Stop there. Sending needs the serial number, a confirmed supply polarity and an OLT whose owner agrees.
The kernel log may contain the serial number: remove it before you publish the log.
