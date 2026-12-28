# **RetroBoy BSP**
The RetroBoy BSP is the main sowftware/Firmware Package that runs on the RetroBoy Hardware.
This BSP will contain the RetroBoy UI application,SD card Controller, Wifi Module, and FPGA Game Core Bitstreams.

## **Features**
- Yocto project BSP Build
- Running latest Linux Image: Scarthgap
- Custom RetroBoy meta-layer containing GameCores

## CheckList
- ✅ Deploy Embedded Linux Test Image on Dev Board Hardware
- ✅ Test Blinky LED Bitstream Upon BOOT
- [ ] Test Blinky LED from C-Program
- [ ] Test RetroBoy UI Application

# **Build Guide: Embedded Linux on the Cora Z7-07S from Scratch**

This guide goes from an empty folder to a Linux login prompt on a Digilent Cora Z7-07S (Zynq-7000S, XC7Z007S).

```
Vivado design --> cora.xsa --> sdtgen --> system device tree --> gen-machineconf --> Yocto machine
                                                                                        |
        login <-- kernel + RAM root filesystem <-- U-Boot <-- FSBL + bitstream <-- bitbake image
```

### Versions used

| Item | Version |
|:--|:--|
| Host OS | Ubuntu 22.04 |
| Vivado (includes `sdtgen`) | 2025.1 |
| poky | tag `yocto-5.0.21` (Scarthgap) |
| meta-arm | tag `yocto-5.0.4` |
| meta-openembedded | `2db6aece32c7f8ebf6015b468e1b4e21de072e3b` |
| meta-virtualization | `e0b994c8457be2b32acf7b904fcc5408156de57a` |
| meta-xilinx | `ce9fb7aa87f9cd1c74cf3f2619227ccf536ed2bb` (`rel-v2025.1`) |

### Progress

Tick a step once its **Check** passes.

- [ ] 1. Prepare the host
- [ ] 2. Build the hardware design (XSA)
- [ ] 3. Generate the system device tree
- [ ] 4. Download the Yocto layers
- [ ] 5. Create the build and add the layers
- [ ] 6. Generate the machine configuration
- [ ] 7. Build the image
- [ ] 8. Prepare the SD card
- [ ] 9. Boot the board

## Step 1: Prepare the host

Have about 100 GB of disk space free. Install the Yocto build tools, plus `fdtget` and a serial terminal:

```bash
sudo apt-get update
sudo apt-get install build-essential chrpath cpio debianutils diffstat file gawk gcc git \
  iputils-ping libacl1 liblz4-tool locales python3 python3-git python3-jinja2 python3-pexpect \
  python3-pip python3-subunit socat texinfo unzip wget xz-utils zstd \
  device-tree-compiler picocom dosfstools parted
sudo locale-gen en_US.UTF-8
sudo usermod -aG dialout $USER     # serial port access: log out and back in afterwards
```

Create the working folder. Its path must not contain spaces. **Set `WORK` again in every new terminal.**

```bash
export WORK=$HOME/retroboy-bsp
mkdir -p $WORK/hw
```

**Check:** `which fdtget picocom` prints two paths, and `groups` includes `dialout`.

## Step 2: Build the hardware design (XSA)

The XSA describes the processor setup (DDR, clocks, UART, SD, Ethernet) and contains the FPGA bitstream. This design enables the processor and blinks an LED from the FPGA fabric.

Get the Digilent board files, and copy `blinkled.vhd` and `blinkled.xdc` from this repo's `XilinxBlockDesign/src`:

```bash
cd $WORK/hw
git clone https://github.com/Digilent/vivado-boards.git
mkdir -p src
cp <path-to-this-repo>/XilinxBlockDesign/src/blinkled.* src/
```

Save this as `$WORK/hw/build.tcl`:

```tcl
set_param board.repoPaths [list [file normalize ./vivado-boards/new/board_files]]

create_project cora_hw ./build -part xc7z007sclg400-1 -force
set_property board_part digilentinc.com:cora-z7-07s:part0:1.1 [current_project]

add_files [glob ./src/*.vhd]
add_files -fileset constrs_1 ./src/blinkled.xdc
update_compile_order -fileset sources_1

create_bd_design "system"

# Processor, configured from the Digilent board preset
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7 ps7
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
    -config {make_external "FIXED_IO, DDR" apply_board_preset "1"} [get_bd_cells ps7]
# Nothing in the fabric uses AXI yet, so turn off the GP0 port
set_property CONFIG.PCW_USE_M_AXI_GP0 0 [get_bd_cells ps7]

# LED blinker in the FPGA fabric
create_bd_cell -type module -reference testled blink_0
create_bd_port -dir I -type clk -freq_hz 125000000 clk
create_bd_port -dir O led
connect_bd_net [get_bd_ports clk] [get_bd_pins blink_0/clk]
connect_bd_net [get_bd_ports led] [get_bd_pins blink_0/led]

validate_bd_design
save_bd_design

set wrapper [make_wrapper -files [get_files system.bd] -top]
add_files -norecurse $wrapper
set_property top system_wrapper [current_fileset]
update_compile_order -fileset sources_1

launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
    error "Build failed - see build/cora_hw.runs/impl_1/runme.log"
}

write_hw_platform -fixed -include_bit -force -file ./cora.xsa
```

Run it. The parentheses keep Vivado's environment settings out of the terminal used for Yocto:

```bash
( source /opt/Xilinx/2025.1/Vivado/settings64.sh && vivado -mode batch -source build.tcl )
```

**Check:** `unzip -l cora.xsa` lists `cora.bit` and `ps7_init.c`.

## Step 3: Generate the system device tree

`sdtgen` converts the XSA into the system device tree (SDT) that the Yocto tools read:

```bash
cd $WORK/hw
( source /opt/Xilinx/2025.1/Vivado/settings64.sh && \
  sdtgen -eval "set_dt_param -dir $WORK/hw/sdt -xsa $WORK/hw/cora.xsa; generate_sdt" )
```

**Required fix.** `sdtgen` sets the board's `compatible` value to `xlnx,cora-z7-07s`. The kernel looks for `xlnx,zynq-7000`; without it, boot stops after `Starting kernel ...`.

```bash
sed -i 's/"xlnx,cora-z7-07s"/"xlnx,zynq-7000"/' sdt/system-top.dts
```

Repeat this fix every time you run `sdtgen`.

**Check:** `grep compatible sdt/system-top.dts | head -1` shows `"xlnx,zynq-7000"`.

## Step 4: Download the Yocto layers

```bash
cd $WORK
git clone -b yocto-5.0.21 https://git.yoctoproject.org/poky
git clone -b yocto-5.0.4  https://git.yoctoproject.org/meta-arm
git clone -b scarthgap    https://git.openembedded.org/meta-openembedded
git clone -b scarthgap    https://git.yoctoproject.org/meta-virtualization
git clone -b rel-v2025.1  https://github.com/Xilinx/meta-xilinx.git

# Pin the layers that follow a moving branch
git -C meta-openembedded   checkout 2db6aece32c7f8ebf6015b468e1b4e21de072e3b
git -C meta-virtualization checkout e0b994c8457be2b32acf7b904fcc5408156de57a
git -C meta-xilinx         checkout ce9fb7aa87f9cd1c74cf3f2619227ccf536ed2bb

# gen-machineconf is a submodule of meta-xilinx
git -C meta-xilinx submodule update --init --recursive
```

"Detached HEAD" messages are expected.

**Check:** `ls meta-xilinx/meta-xilinx-core/gen-machine-conf` lists `gen-machineconf`.

## Step 5: Create the build and add the layers

This creates `$WORK/build` and moves you into it:

```bash
cd $WORK
source poky/oe-init-build-env $WORK/build
```

Add the layers, then create the project's own layer:

```bash
bitbake-layers add-layer \
  $WORK/meta-openembedded/meta-oe \
  $WORK/meta-openembedded/meta-python \
  $WORK/meta-openembedded/meta-networking \
  $WORK/meta-openembedded/meta-filesystems \
  $WORK/meta-virtualization \
  $WORK/meta-arm/meta-arm-toolchain \
  $WORK/meta-arm/meta-arm \
  $WORK/meta-xilinx/meta-microblaze \
  $WORK/meta-xilinx/meta-xilinx-core \
  $WORK/meta-xilinx/meta-xilinx-standalone \
  $WORK/meta-xilinx/meta-xilinx-standalone-sdt

bitbake-layers create-layer $WORK/meta-RetroBoy
bitbake-layers add-layer $WORK/meta-RetroBoy
```

Add the project settings. Six jobs suits a 12-thread PC with 16 GB of RAM:

```bash
cat >> conf/local.conf <<'EOF'

LICENSE_FLAGS_ACCEPTED += "xilinx"
BB_NUMBER_THREADS = "6"
PARALLEL_MAKE = "-j 6"
EOF
```

**Check:** `bitbake-layers show-layers` lists `meta-RetroBoy` and four `xilinx` layers.

## Step 6: Generate the machine configuration

`gen-machineconf` turns the SDT into a Yocto machine named `zynq-cora-sdt-retroboy`. It builds some helper tools first, so the first run can be slow.

```bash
export PATH=$PATH:$WORK/meta-xilinx/meta-xilinx-core/gen-machine-conf
gen-machineconf parse-sdt \
  --hw-description $WORK/hw/sdt \
  -c $WORK/meta-RetroBoy/conf \
  -l $WORK/build/conf/local.conf \
  --machine-name zynq-cora-sdt-retroboy
```

**Check:** `grep '^MACHINE =' conf/local.conf` prints `MACHINE = "zynq-cora-sdt-retroboy"`, and this file exists:

```bash
ls $WORK/meta-RetroBoy/conf/machine/zynq-cora-sdt-retroboy.conf
```

> The generated machine file stores the absolute path to `hw/sdt` in `SDT_URI`. If you move the project, update both `SDT_URI` lines and start with a new `build/tmp`.

## Step 7: Build the image

```bash
bitbake core-image-minimal
```

The first build downloads and compiles everything, so expect it to take hours. If it stops, run the same command again and it will continue.

**Check:** the output ends with `Tasks Summary: ... all succeeded`, and this prints `xlnx,zynq-7000`:

```bash
fdtget $WORK/build/tmp/deploy/images/zynq-cora-sdt-retroboy/system.dtb / compatible
```

## Step 8: Prepare the SD card

Run `lsblk` before and after inserting the card to find its name.

> **Warning:** the next commands erase the whole device. Check the name and size in `lsblk` first.

```bash
CARD=/dev/sdX          # replace X with your card's letter
PART=${CARD}1          # for a card named /dev/mmcblk0, use PART=${CARD}p1
lsblk $CARD
```

```bash
sudo umount ${CARD}?* 2>/dev/null
sudo parted -s $CARD mklabel msdos mkpart primary fat32 1MiB 1025MiB set 1 boot on
sudo mkfs.vfat -F 32 -n BOOT $PART
```

Copy the five boot files. Two are renamed, because the board looks for these exact names:

```bash
IMG=$WORK/build/tmp/deploy/images/zynq-cora-sdt-retroboy
MNT=$(mktemp -d)
sudo mount $PART $MNT
sudo cp $IMG/boot.bin $MNT/BOOT.BIN
sudo cp $IMG/boot.scr $IMG/uImage $IMG/system.dtb $MNT/
sudo cp $IMG/core-image-minimal-zynq-cora-sdt-retroboy.rootfs.cpio.gz.u-boot $MNT/rootfs.cpio.gz.u-boot
ls -lh $MNT
sudo umount $MNT
```

| File | Purpose |
|:--|:--|
| `BOOT.BIN` | First-stage boot loader (FSBL), FPGA bitstream and U-Boot |
| `boot.scr` | U-Boot script that loads the files below |
| `uImage` | Linux kernel |
| `system.dtb` | Device tree |
| `rootfs.cpio.gz.u-boot` | Root filesystem, loaded into RAM |

**Check:** `ls` shows all five files, and `umount` finishes without an error.

## Step 9: Boot the board

1. With the power off, insert the card and set the boot-mode jumper to SD (JP2; confirm in the Cora Z7 reference manual).
2. Connect the USB-UART port to the PC and open the console. If nothing appears, try `/dev/ttyUSB0`.
   ```bash
   picocom -b 115200 /dev/ttyUSB1
   ```
3. Reset the board to see the boot from the beginning.
4. Log in as `root`. There is no password. To leave picocom, press `Ctrl-A` then `Ctrl-X`.

Without a network cable or DHCP server, boot pauses briefly at `udhcpc: broadcasting discover`.

**Check:** the LED blinks, and `uname -r` starts with `6.12.10-xilinx`.

> The root filesystem is in RAM, so changes made on the board are lost at power-off.

## Troubleshooting

| Symptom | Cause and fix |
|:--|:--|
| Boot stops after `Starting kernel ...` | Usually the wrong `compatible` value. Stop at the `Zynq>` prompt, run `fatload mmc 0:1 0x200000 system.dtb`, `fdt addr 0x200000`, then `fdt print / compatible`. If it isn't `xlnx,zynq-7000`, redo the Step 3 fix, then Steps 6 to 8. |
| Kernel fails before the console starts | At `Zynq>`, run `setenv bootargs "console=ttyPS0,115200 earlycon=cdns,mmio,0xe0000000 root=/dev/ram0 rw"`, then `boot`, to see early messages. |
| `TMPDIR has changed location` | The project was moved. Rename `build/tmp*` and rebuild. Keep `downloads` and `sstate-cache`. |
| `bitbake: command not found` | New terminal: set `WORK`, then run `source $WORK/poky/oe-init-build-env $WORK/build`. |
| `No Valid Environment Area found` in U-Boot | Harmless. U-Boot is using its default settings. |
