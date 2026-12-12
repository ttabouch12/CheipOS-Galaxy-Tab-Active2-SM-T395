# Sound on the Galaxy Tab Active2 (Exynos 7870) — status

## Hardware
- **Codec**: Samsung COD3026X on `hsi2c0` address 0x04 (speaker amp, earpiece, headphones, mics).
- **Mixer**: s1402x "audio mixer" in DISPAUD at 0x14880000, between the AP I2S and the codec.
- **I2S**: I2S0 at 0x148a0000 (`samsung,exynos7-i2s`), pins gpz1-0/2/3/4 function 2.
- **DMA**: PL330 "ADMA" at 0x14890000.
- **Clocks** (vendor IDs): 412 gate_dispaud_mixer, 413 gate_dispaud_mi2s_aud, 414 gate_dispaud_mi2s_amp, 462 d1_dispaud_mi2s, 463 d1_dispaud_mixer.

## Done
- `sound/soc/codecs/cod3026x.c` — new ASoC codec driver (playback paths: SPKOUT, EPOUT, HPOUTL/R). Binds as `0-0004`.
- `sound/soc/samsung/exynos7870-audmixer.c` — mixer driver using Samsung's register sequence. Probes OK.
- Device tree nodes and a `simple-audio-card` with widgets *Speaker*, *Earpiece*, *Headphones*.
- Planned stereo layout: **speaker = left, earpiece = right** (the earpiece is used as a second speaker), headphones = normal stereo.

## Blocker: the ADMA hangs the bus
- With `PL330_DMA=y` the kernel panics at boot in `amba_read_periphid` (synchronous external abort reading 0x14890fe0).
- With `PL330_DMA=m`, loading it freezes the tablet.
- Facts measured from userspace: DISPAUD CMU gates 0x148d0810/0814 = 0xf, 0x82c = 0x3, 0x830 = 0x1 (open); `DISPAUD_CFG` 0x148f1000 = 0 (no reset asserted); mixer 0x14880000 reads 0x3; ADMA ID registers read 0 or hang.
- Suspects: (1) the ADMA is configured secure by TrustZone (the vendor kernel routes audio through the LPASS/ABOX path with an SMC), (2) Q-channel auto clock gating keeps the block off until a QCH override is written, (3) a missing PMU power domain / LPASS enable step.
- Safety: the audio modules are blacklisted in `/etc/modprobe.d/gta2-audio-blacklist.conf`, so the system always boots. Do not remove it unless you are testing with a way to force a reboot.

## Next steps
1. Find the QCH and secure-config registers for DISPAUD in the vendor tree (`drivers/soc/samsung/`, `exynos7870 cal`), and the SMC used by `lpass` on 7870.
2. If the ADMA stays unreachable: use I2S without DMA is not practical; alternatively ask the secure world (SMC) to release it as the vendor driver does.
