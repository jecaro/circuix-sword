variant: nixos-hardware:
{ config, lib, pkgs, ... }:
assert builtins.elem variant [ "320x240" "640x480" ];
{
  imports = [
    nixos-hardware.nixosModules.raspberry-pi-3
    (import ./kernel.nix nixos-hardware)
  ];

  boot = {
    # Timeout before the loader boots the default menu item
    loader.timeout = 1;
    # Only what is needed to mount the root partition from the SD card
    initrd = {
      includeDefaultModules = false;
      availableKernelModules = [ "mmc_block" ];
      # No TPM on the board
      systemd.tpm2.enable = false;
      # Faster to decompress than zstd on the Cortex-A53
      compressor = "lz4";
      # Smaller to read for U-Boot, decompresses as fast as the default level
      compressorArgs = [ "-l" "-12" ];
    };
    # Required for GPIO to work
    kernelParams = [ "iomem=relaxed" ];
    # Turn off the buildin audio module. The speaker uses a MicroII USB sound
    # card.
    blacklistedKernelModules = [ "snd_bcm2835" ];
    # The audio modules with the volume fix
    extraModulePackages = [
      (pkgs.callPackage ./snd-usb-audio-modules {
        # Make sure the module targets the same kernel the system
        # is using
        kernel = config.boot.kernelPackages.kernel;
      })
    ];
  };

  hardware = {
    # Set by sd-image.nix, fills the initrd with modules for other boards
    enableAllHardware = lib.mkForce false;

    # The wifi firmware
    firmware = lib.mkForce [ pkgs.rtl8723-firmware ];
    # The kernel is built without firmware decompression
    firmwareCompression = "none";

    # Enable opengl for SDL2 to use
    graphics.enable = true;

    deviceTree = {
      enable = true;
      # That's the device tree we generate with the overlay applied. If we dont
      # set the device tree name here the kernel picks the one in the FIRMWARE
      # partition which does not have the overlay applied.
      name = "broadcom/bcm2710-rpi-cm3.dtb";

      # Only keep the one for the CM3
      filter = lib.mkDefault "bcm2710-rpi-cm3.dtb";

      # Adapted from: https://github.com/NixOS/nixpkgs/issues/320557#issuecomment-2176067772
      overlays = map
        (name: {
          inherit name;

          dtsFile = pkgs.runCommand "dtoverlay-${name}" { } ''
            cd ${config.boot.kernelPackages.kernel.src}/arch/arm/boot/dts/overlays
            ${pkgs.ovmerge}/bin/ovmerge ${name} | sed "s/brcm,bcm2835/brcm,bcm2837/g" > $out
          '';
        })
        [
          # The wifi chip needs the sdio overlay
          "sdio-overlay.dts,poll_once=false"
          # For safe shutdown
          "gpio-poweroff-overlay.dts,gpiopin=39,active_low=\"y\""
          # Hardware acceleration for SDL2
          "vc4-kms-v3d-overlay.dts,nohdmi"
          # Specific settings for the screen
          # see https://forums.raspberrypi.com/viewtopic.php?t=363239
          (if variant == "320x240" then
            "vc4-kms-dpi-generic-overlay.dts,hactive=320,hfp=20,hsync=30,hbp=38,hsync-invert,vactive=240,vfp=4,vsync=3,vbp=10,vsync-invert,clock-frequency=9600000,bus-format=0x1009,de-invert,rotate=180"
          else
            "vc4-kms-dpi-generic-overlay.dts,hactive=640,hfp=32,hsync=48,hbp=88,vactive=480,vfp=13,vsync=3,vbp=32,clock-frequency=32000000,bus-format=0x1009,rotate=180"
          )
        ]
      ;
    };
  };

}

