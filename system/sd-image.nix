variant:
{ config, lib, modulesPath, pkgs, ... }:
assert builtins.elem variant [ "320x240" "640x480" ];
{
  imports = [
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
  ];

  image.baseName = "circuix-${variant}";

  # Compressing is slow. Turn this off if you need to iterate on the image.
  sdImage.compressImage = true;

  # The firmware partition is populated by nixos-hardware
  hardware.raspberry-pi = {
    firmware.uboot = {
      enable = true;
      package = pkgs.ubootRaspberryPi3_64bit;
    };

    configtxt = {
      settings = {
        all = {
          # Raspberry Pi OS defaults we don't want
          arm_boost = lib.mkForce null;
          camera_auto_detect = lib.mkForce null;
          disable_fw_kms_setup = lib.mkForce null;
          disable_overscan = lib.mkForce null;
          display_auto_detect = lib.mkForce null;
          dtparam = lib.mkForce null;
          max_framebuffers = lib.mkForce null;

          # Prevent the firmware from smashing the kernel framebuffer setup when it
          # shows low-voltage or overtemperature warnings
          avoid_warnings = true;

          # Some settings from the original config.txt
          gpu_mem_256 = 128;
          gpu_mem_512 = 256;
          gpu_mem_1024 = 256;
          overscan_scale = 1;

          # Legacy config for the display. Allow the screen to turn on after a
          # couple of seconds, then KMS takes over.
          # See: https://forums.raspberrypi.com/viewtopic.php?t=386588
          gpio = "0-21=a2";
          display_lcd_rotate = 2;
          enable_dpi_lcd = 1;
          dpi_group = 2;
          dpi_mode = 87;
        } //
        (if variant == "320x240" then {
          dpi_output_format = 24597;
          dpi_timings = "320 1 20 30 38 240 1 4 3 10 0 0 0 60 0 9600000 1";
        } else {
          dpi_output_format = 516117;
          dpi_timings = "640 1 32 48 88 480 1 13 3 32 0 0 0 60 0 32000000 1";
        });

        # Otherwise the serial output is garbled
        pi3.core_freq = 250;
      };

      # The overlays are applied to the generation device tree, see hardware.nix
      deviceTreeOverlays = lib.mkForce { };
    };
  };

  boot = {
    # U-Boot loads the generation device tree, which has our overlays
    loader.generic-extlinux-compatible.useGenerationDeviceTree = true;

    # Only print errors on the consoles, printing slows down the boot
    consoleLogLevel = 4;

    supportedFilesystems = {
      # Disable building zfs, it takes a long time
      zfs = lib.mkForce false;
      # cifs pull python dependencies
      cifs = lib.mkForce false;
    };
  };
}
