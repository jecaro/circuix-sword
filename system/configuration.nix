{ lib, pkgs, withFlashCSFirmware, ... }:
{
  nixpkgs = {
    # For fbneo
    config.allowUnfree = true;
    # Remove nixpkgs sources from the closure
    flake = {
      setFlakeRegistry = false;
      setNixPath = false;
    };
  };

  # Disable virtual consoles
  console.enable = false;

  i18n.defaultLocale = "en_US.UTF-8";
  time.timeZone = "Europe/Paris";

  networking = {
    hostName = "circuix";
    firewall.enable = false;
    # The kernel is built without IPv6
    enableIPv6 = false;

    useDHCP = false;
    networkmanager = {
      enable = true;
      plugins = lib.mkForce [ ];
      # Without this option, when one call `nmcli radio wifi off`, reboot, then
      # call `nmcli radio wifi on`, the wifi is unable to reconnect until the
      # next reboot.
      wifi.scanRandMacAddress = false;
    };
    # No modem on the device
    modemmanager.enable = false;
  };

  users.users.pi = {
    isNormalUser = true;
    initialPassword = "raspberry";
    extraGroups = [
      "audio"
      # To be able to use the joypad
      "input"
      # Enable the user to change the wifi settings
      "networkmanager"
      # To be able to use the frame buffer
      "video"
      # Enable ‘sudo’ for the user.
      "wheel"
    ];
  };

  security.sudo.wheelNeedsPassword = false;

  nix.settings.trusted-users = [ "pi" "root" ];

  environment.systemPackages = [
    pkgs.alsa-utils
    pkgs.cs-hud
    pkgs.retroarch
    pkgs.nvi
    pkgs.wiringpi
  ] ++ lib.lists.optional withFlashCSFirmware pkgs.flash-cs-firmware;

  services = {
    dbus.implementation = "broker";
    openssh.enable = true;
    # Dont keep too much logs
    journald.settings.Journal.SystemMaxUse = "50M";
    # The root is a plain partition, no LVM
    lvm.enable = false;
  };

  systemd = {
    # Mask the generators for features the device doesn't have, they slow down
    # the boot
    generators = lib.genAttrs [
      "systemd-bless-boot-generator"
      "systemd-clonesetup-generator"
      "systemd-cryptsetup-generator"
      "systemd-factory-reset-generator"
      "systemd-gpt-auto-generator"
      "systemd-hibernate-resume-generator"
      "systemd-imds-generator"
      "systemd-import-generator"
      "systemd-integritysetup-generator"
      "systemd-ssh-generator"
      "systemd-system-update-generator"
      "systemd-tpm2-generator"
      "systemd-veritysetup-generator"
    ] (_: "/dev/null");

    services = {

      # Dont wait to be online to carry on with the boot process
      NetworkManager-wait-online.enable = false;

      cs-hud = {
        description = "Circuit Sword HUD/OSD Service";
        wantedBy = [ "multi-user.target" ];
        after = [ "dev-ttyACM0.device" ];
        wants = [ "dev-ttyACM0.device" ];
        path = [
          # cs-hud uses amixer to change the volume
          pkgs.alsa-utils
          # it also needs to be able to find cs_shutdown.sh
          pkgs.cs-hud
        ];
        serviceConfig = {
          ExecStart = "${pkgs.cs-hud}/bin/cs-hud";
          Group = "users";
          # Make the socket readable by the group users
          UMask = "0002";
        };
      };

      retroarch = {
        description = "retroarch Service";
        wantedBy = [ "multi-user.target" ];
        # Start without waiting for basic.target, RetroArch doesn't use D-Bus
        unitConfig.DefaultDependencies = false;
        after = [ "sysinit.target" ];
        requires = [ "sysinit.target" ];
        # Still stopped cleanly on shutdown, so it saves its config
        conflicts = [ "shutdown.target" ];
        before = [ "shutdown.target" ];
        path = [
          pkgs.gawk
          pkgs.networkmanager
          pkgs.retroarch
        ];
        serviceConfig = {
          User = "pi";
          ExecStart = pkgs.writeShellScript "start-retroarch.sh" ''
            # Bootstrap the config if it does not exist
            if [ ! -d ~/.config/retroarch ]; then
              mkdir -p ~/.config
              cp -r ${../files/retroarch} ~/.config/retroarch
              chmod u+w -R ~/.config/retroarch
            fi

            # Start retroarch
            exec ${pkgs.retroarch}/bin/retroarch
          '';
        };
        environment = { CS_HUD_SOCKET = "/tmp/cs-hud.sock"; };
      };
    };
  };

  system = {
    disableInstallerTools = true;
    # Faster than the bash activation script at boot
    nixos-init.enable = true;
    stateVersion = "24.11";
  };
}
