# GPON drivers (experimental)

**Nothing here has run on this router.** The drivers are optional. The normal build does not use
`patches/gpon`, so it does not change.

## Contents

| File | What |
|---|---|
| `980-01`, `980-02` | xPON PHY driver: the unchanged import, then the changes for the EN7523 |
| `980-03`, `980-04` | optical front end with the EN7571, same way |
| `980-05`, `980-06` | xPON core, OAM (EPON) and OMCI agent, same way |
| `980-07` | **prototype**: hooks in `airoha_eth` for the MAC |
| `980-08`, `980-09` | **prototype**: MAC driver with PLOAM, the import and the changes |
| `dt/en7523-gpon.dtsi` | device tree nodes of the SoC, all disabled; its header names what the board has to add |
| `gpon/config` | kernel symbols |
| `gpon/modules.mk` | kernel module packages |

The imports come from [Sirherobrine23/airoha_kernel](https://github.com/Sirherobrine23/airoha_kernel),
commit `be17661b`, by Matheus Sampaio Queiroga and the authors named in the files. The changes come from
the ports to the vGP-42X6V1 and the GW040-NS. Everything is GPL-2.0, see the SPDX line of each file.

## What is wrong with 980-07

It must not be merged as it is. It takes more from another port than GPON needs:

* the entries of the hardware flow table become 64 bytes instead of 80, for every SoC. NAT offload that
  works today may stop working, and EN7581 and AN7583 would need their own test;
* the PPE takes only IPv4 TCP by default (`airoha_eth.en7523_offload`);
* some comments still name the port it comes from.

The way forward is a small patch with only the hooks. Until then use it to read and to compile.

## Build

After step 3 of [BUILD.md](BUILD.md):

```bash
cp $REPO/dt/en7523-gpon.dtsi target/linux/airoha/dts/
cp $REPO/patches/gpon/*.patch target/linux/airoha/patches-6.18/
cat $REPO/gpon/config >> target/linux/airoha/en7523/config-6.18
cat $REPO/gpon/modules.mk >> target/linux/airoha/modules.mk
```

Then select the packages under *Kernel modules*, *Other modules*.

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
