# Kernel trimmed down to the hardware of the Circuit Sword
nixos-hardware:
{ lib, pkgs, ... }:
let
  inherit (lib.kernel) no;

  vendors = prefix: names:
    lib.genAttrs (map (name: "${prefix}_${name}") names) (_: no);
in
{
  boot = {
    # Start from the Raspberry Pi defconfig only, without the nixpkgs common
    # config and without building every possible module
    kernelPackages = pkgs.linuxPackagesFor
      ((pkgs.callPackage "${nixos-hardware}/raspberry-pi/common/kernel.nix" {
        rpiVersion = 3;
      }).override {
        autoModules = false;
        enableCommonConfig = false;
      });

    kernelPatches = [{
      # Stock snd-usb-audio gives the MicroII sound card a -1dB to 0dB volume
      # range, way too loud. Patch recreated from:
      # https://github.com/weese/Circuit-Sword/tree/5241ded2721c560d20aa9f9912809b9221f190de/sound-module
      name = "snd-usb-audio-fix-volume";
      patch = ./snd-usb-audio-fix-volume.patch;
    } {
      name = "circuix-config";
      patch = null;
      structuredExtraConfig = {
        # The wifi chip
        RTL8723BS = lib.kernel.module;

        # No camera, DVB, webcam, radio or IR remote
        MEDIA_SUPPORT = no;
        RC_CORE = no;
        STAGING_MEDIA = no;

        # No audio HAT, the sound card is on USB
        SND_BCM2835_SOC_I2S = no;

        # Unused buses and devices
        BT = no;
        CAN = no;
        IEEE802154 = no;
        IIO = no;
        INPUT_TOUCHSCREEN = no;
        FB_TFT = no;
        NFC = no;
        W1 = no;

        # The USB port is host only
        USB_GADGET = no;
        USB_SERIAL = no;

        # No firewall, no PPP, no RAID nor LVM
        MD = no;
        NETFILTER = no;
        PPP = no;

        # The first tracer to register waits a second at boot for the trace
        # events update
        FTRACE = no;
        # Unused debuggers, KGDB selects kprobes
        KGDB = no;
        KPROBES = no;
        # systemd probes the BPF cgroup features at boot, it takes half a
        # second
        CGROUP_BPF = no;
        # systemd loads the module at boot, IPv4 is enough
        IPV6 = no;

        # Unused filesystems, virtualization and security modules
        F2FS_FS = no;
        VIRTUALIZATION = no;
        SECURITY_APPARMOR = no;
        PCI = no;
      }
      # Only the wifi chip and the USB Ethernet dongles are used
      // vendors "NET_VENDOR" [
        "3COM" "8390" "ADAPTEC" "ADI" "AGERE" "ALACRITECH" "ALTEON" "AMAZON"
        "AMD" "AQUANTIA" "ARC" "ASIX" "ATHEROS" "BROADCOM" "BROCADE" "CADENCE"
        "CAVIUM" "CHELSIO" "CISCO" "CORTINA" "DAVICOM" "DEC" "DLINK" "EMULEX"
        "ENGLEDER" "EZCHIP" "FUNGIBLE" "GOOGLE" "HISILICON" "HUAWEI" "I825XX"
        "INTEL" "LITEX" "MARVELL" "MELLANOX" "META" "MICREL" "MICROCHIP"
        "MICROSEMI" "MICROSOFT" "MYRI" "NATSEMI" "NETERION" "NETRONOME" "NI"
        "NVIDIA" "OKI" "PACKET_ENGINES" "PENSANDO" "QLOGIC" "QUALCOMM" "RDC"
        "REALTEK" "RENESAS" "ROCKER" "SAMSUNG" "SEEQ" "SILAN" "SIS" "SMSC"
        "SOCIONEXT" "SOLARFLARE" "STMICRO" "SUN" "SYNOPSYS" "TEHUTI" "TI"
        "VERTEXCOM" "VIA" "WANGXUN" "WIZNET" "XILINX"
      ]
      // vendors "WLAN_VENDOR" [
        "ADMTEK" "ATH" "ATMEL" "BROADCOM" "INTEL" "INTERSIL" "MARVELL"
        "MEDIATEK" "MICROCHIP" "PURELIFI" "QUANTENNA" "RALINK" "REALTEK" "RSI"
        "SILABS" "ST" "TI" "ZYDAS"
      ];
    }];
  };
}
