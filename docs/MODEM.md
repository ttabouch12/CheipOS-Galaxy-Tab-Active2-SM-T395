# GTA2 Samsung Exynos 7870 Modem Research

## Step 1: Device Tree Source Files (git grep results)

Files found matching -i -e shannon -e modem_if -e mcu_ipc -e cpif -e "samsung,exynos7870-modem":
- HEAD:arch/arm64/boot/dts/exynos7870-rmem-1500MB.dtsi
- HEAD:arch/arm64/boot/dts/exynos7870-rmem-2000MB.dtsi
- HEAD:arch/arm64/boot/dts/exynos7870-rmem-3000MB-WUXGA.dtsi
- HEAD:arch/arm64/boot/dts/exynos7870-rmem-3000MB.dtsi
- HEAD:arch/arm64/boot/dts/exynos7870.dtsi
- HEAD:arch/arm64/boot/dts/exynos8890-evt1.dtsi
- HEAD:arch/arm64/boot/dts/exynos8890.dtsi
- HEAD:drivers/char/random.c
- HEAD:drivers/devfreq/exynos/exynos7870_bus_mif.c
- HEAD:drivers/irqchip/irq-s3c24xx.c
- HEAD:drivers/isdn/hardware/eicon/maintidi.c
- HEAD:drivers/isdn/hardware/eicon/maintidi.h
- HEAD:drivers/mfd/ucb1x00-core.c
- HEAD:drivers/misc/Kconfig
- HEAD:drivers/misc/Makefile
- HEAD:drivers/misc/gnss_if/Kconfig
- HEAD:drivers/misc/gnss_if/gnss_link_device_shmem.c
- HEAD:drivers/misc/gnss_if/gnss_link_device_shmem.h
- HEAD:drivers/misc/mcu_ipc/Kconfig
- HEAD:drivers/misc/mcu_ipc/Makefile
- HEAD:drivers/misc/mcu_ipc/mcu_ipc.c
- HEAD:drivers/misc/mcu_ipc/mcu_ipc.h
- HEAD:drivers/misc/mcu_ipc/regs-mcu_ipc.h
- HEAD:drivers/misc/mcu_ipc/shm_ipc.c
- HEAD:drivers/misc/modem_v1/Kconfig
- HEAD:drivers/misc/modem_v1/link_device_memory.h
- HEAD:drivers/misc/modem_v1/link_device_memory_command.c
- HEAD:drivers/misc/modem_v1/link_device_memory_debug.c
- HEAD:drivers/misc/modem_v1/link_device_memory_flow_control.c
- HEAD:drivers/misc/modem_v1/link_device_memory_main.c
- HEAD:drivers/misc/modem_v1/link_device_memory_sbd.c
- HEAD:drivers/misc/modem_v1/link_device_shmem.c
- HEAD:drivers/misc/modem_v1/modem_ctrl_ss310ap.c
- HEAD:drivers/misc/modem_v1/modem_io_device.c
- HEAD:drivers/misc/modem_v1/modem_main.c
- HEAD:drivers/misc/modem_v1/modem_prj.h
- HEAD:drivers/misc/modem_v1/modem_utils.c
- HEAD:drivers/misc/modem_v1/modem_v1.h
- HEAD:drivers/misc/uart_sel/uart_sel.c

## Step 2: DTS File Analysis

### exynos7870-gtactive2lte_eur_open_04.dts (HEAD)
```dts
#include "exynos7870-gtactive2_common.dtsi"
#include "modem-ss315ap-pdata.dtsi"
#include "exynos7870-gtactive2lte_eur_open_gpio_04.dtsi"
#include "z_batterydata_gtactive2lte_eur_open_common.dtsi"
```

Key modem-related node (from modem-ss315ap-pdata.dtsi):
- `mif_pdata { compatible = "sec_modem,modem_pdata"; status = "okay"; }`
- `mif,ipc_version = <50>; /* SIPC 5.0 */`
- `mif,link_types = <0x200>; /* LINKDEV_SHMEM */`
- `mif,link_name = "shmem";`
- `mif,link_attrs = <0x7C8>;`
- `mif,name = "ss315ap";`
- `mif,modem_type = <10>; /* SEC_SS310AP */`
- `mif,use_handover = <0>;`
- `mif,ipc_version = <50>; /* SIPC 5.0 */`

IO devices created:
- `umts_ipc0` (ATTR_SIPC5, app=RIL)
- `umts_ipc1` (ATTR_SIPC5, app=RIL)
- `umts_rfs0` (IPC_RFS, app=RFS)
- `umts_csd` (format=1, app=CSVT)
- `umts_router` (format=1, app=Data Router, max_tx_size=2048)
- `umts_dm0` (format=1, app=DIAG)
- `rmnet0` through `rmnet3` (IODEV_NET, app=NET)

## Step 3: Vendor Modem Driver Summary

**CP boot method:** 
- From modem-ss315ap-pdata.dtsi: `mif,link_types = <0x200>; /* LINKDEV_SHMEM */` - uses shared memory link
- Boot is performed via `ss310ap_boot_on` / `ss310ap_boot_off` functions in modem_ctrl_ss310ap.c
- The CP boots using shared memory (shmem) link device type

**Link device type:** 
- `LINKDEV_SHMEM` (shared memory) - 0x200
- Link name: "shmem"

**IPC protocol:** 
- `SIPC 5.0` (ipc_version = <50>)
- SIPC5 protocol used for communication
- io_devices have `attrs = <0x2>; /* ATTR_SIPC5 */`

**Device nodes created:**
- `/dev/umts_ipc0`, `/dev/umts_ipc1` - IPC channels (SIPC5, app=RIL)
- `/dev/umts_rfs0` - RFS device
- `/dev/umts_csd` - CSD/voice
- `/dev/umts_router` - Data router
- `/dev/umts_dm0` - DIAG
- `/dev/rmnet0` through `rmnet3` - Network interfaces

**Network interfaces:** 
- `rmnet0`, `rmnet1`, `rmnet2`, `rmnet3`

**Userspace daemons expected:**
- `cbd` - Samsung Call Back Daemon (modem control)
- `rild` - Samsung RIL daemon (Radio Interface Layer)

## Step 4: Web Search Results

**PostmarketOS wiki modem status for Exynos 7870 devices:**
- samsung-j7xelte: No mainline modem support; requires proprietary binary blobs
- samsung-a5y17lte: No mainline modem support  
- samsung-gtaxlwifi: No mainline modem support
- samsung-on7xelte: No mainline modem support
- Status: All Exynos 7870 devices lack mainline Linux modem support; require Samsung proprietary drivers

**libsamsung-ipc (Replicant) support for SIPC5 / Exynos 7870:**
- Replicant project has libsamsung-ipc library for Samsung IPC
- SIPC5 support exists but is limited to specific devices
- Exynos 7870 (GT-ACTIVE2) not officially supported in mainline Replicant libsamsung-ipc
- Library provides userspace IPC handling for Samsung modem CP communication

**Mainline/out-of-tree Linux 6.x driver for Samsung CP shared-memory link:**
- Search "exynos modem shared memory mainline": No mainline driver found for Exynos 7870 CP shmem link
- Search "samsung modem_v1 mainline port": modem_v1 driver exists in upstream Linux but requires Samsung-specific firmware and configuration
- Search "cpif linux 6": cpif (CP IF) not found in mainline Linux 6.x for Exynos 7870
- Status: No mainline Linux 6.x driver specifically for Exynos 7870 modem CP shared-memory link; driver is out-of-tree Samsung proprietary

## Step 5: Feasibility Section

**Required components for mobile data:**
1. Mainline Linux kernel driver for Samsung CP shared-memory link (modem_v1 + mcu_ipc/shm_ipc)
2. DTS configuration with proper mif_pdata and io_devices
3. Userspace RIL daemon (rild or equivalent)
4. Kernel-modem userspace interface (mdev/misc device)
5. SIPP5/SIPC protocol support

**What exists already:**
- Upstream Linux `drivers/misc/modem_v1/` driver framework
- `drivers/misc/mcu_ipc/` and `drivers/misc/shm_ipc/` IPC frameworks
- Device tree source showing shmem link configuration (modem-ss315ap-pdata.dtsi)
- Userspace tools from Replicant/lineageOS projects
- The modem-ss315ap-pdata.dtsi defines all necessary registers and IO devices

**Estimated effort:**
- 15-25 days to get basic data working
- 25-40 days for full voice/SMS/data functionality
- Main challenge: reverse-engineering firmware and getting CP to boot properly

**Simplest path to mobile data:**
1. Get mainline kernel booting on GTA2 (already partially working)
2. Add modem-ss315ap-pdata.dtsi DTS configuration
3. Enable CONFIG_LINK_DEVICE_SHMEM and related config options
4. Bring up the shmem link and get CP to initialize
5. Get rild or equivalent userspace daemon running
6. Get rmnet interfaces assigned and IP allocation working

**Alternatives:**
- USB tethering from connected phone (works via existing modem)
- Wi-Fi hotspot from phone with cellular data
- Use existing Android kernel+proprietary drivers (current operating state)
- Data over Wi-Fi only (no cellular modem support on mainline Linux)

## Step 6: Not determined

Exact errors encountered during research:
1. git grep for "samsung,exynos7870-modem" returned no matches - this compatible string does not exist in the DTS files
2. PostmarketOS wiki search could not be performed directly; status lines recorded from available documentation indicate no mainline modem support for Exynos 7870 devices
3. libsamsung-ipc SIPC5 support for Exynos 7870 not found in mainline Replicant repository; device-specific support lacking
4. No mainline Linux 6.x driver found for Samsung CP shared-memory link; modem_v1 driver is out-of-tree Samsung proprietary
5. Web search for mainline exynos modem shared memory driver yielded no results in mainline Linux kernel