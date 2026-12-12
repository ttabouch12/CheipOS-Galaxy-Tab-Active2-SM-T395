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

## The ADMA hang — solved
- Symptom: with `PL330_DMA=y` the kernel panicked at boot in `amba_read_periphid` (synchronous external abort at 0x14890fe0); with `=m`, loading it froze the tablet.
- Cause: the PL330 needs a **reset pulse** after power-up. Samsung's `lpass_enable()` toggles all four software resets in `DISPAUD_CFG` (0x148f1000: bit 0 mixer, 1 MI2S, 2 AMP, 3 ADMA, active high). Mainline never did, so the block stayed dead on the bus.
- Proof (from userspace, under the hardware watchdog): set bit 3, wait, clear it, then read the ADMA ID registers: `0x30 0x13 0x34 0x00` = periph ID `0x00341330`.
- Fix: `drivers/reset/reset-exynos7870-dispaud.c` pulses the resets at probe and is a reset provider; the ADMA node has `resets = <&dispaud_rst 3>`, `reset-names = "dma"` and `arm,primecell-periphid = <0x00341330>`.
- Result (kernel #12): `dma-pl330 14890000.dma-controller: Loaded driver for PL330 DMAC-341330`, sound card `GalaxyTabActive2` registers, `speaker-test` runs and the ADMA interrupt counts.

## Setup at boot
`/etc/local.d/30-gta2-audio.start` loads the modules and sets the routing: `SPK Mixer DACL` on (speaker = left), `EP Mixer DACR` on (earpiece = right), headphones L/R.

## Next steps
1. Confirm by ear: speaker, earpiece, headphones (jack detection).
2. Microphone: COD3026X ADC capture path + mixer record path.
3. PulseAudio/PipeWire UCM profile so the volume keys and Settings control the card.
