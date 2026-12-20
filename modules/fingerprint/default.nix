{
  config,
  lib,
  pkgs,
  ...
}: let
  fp5 = config.hardware.fairphone5;
  tools = pkgs.fp5-fingerprint-tools;
  # Both helpers use the privileged QSEECOM interface. Only the supplicant needs
  # access to the UFS replay-protected memory block (RPMB).
  helperConfig = {
    Type = "notify";
    TimeoutStartSec = "15s";
    DevicePolicy = "closed";
    DeviceAllow = ["/dev/teepriv0 rw"];
    NoNewPrivileges = true;
    ProtectHome = true;
    ProtectSystem = "strict";
    PrivateTmp = true;
    RestrictAddressFamilies = ["AF_UNIX"];
    UMask = "0077";
  };
in {
  options.hardware.fairphone5.fingerprint.enable = lib.mkEnableOption ''
    Fairphone 5 power-button fingerprint reader via QSEECOM and fprintd.
    Requires the unfree focal32 firmware and uses persistent secure storage.
  '';

  config = lib.mkIf fp5.fingerprint.enable {
    assertions = [
      {
        assertion = fp5.enable;
        message = "`hardware.fairphone5.fingerprint.enable` requires `hardware.fairphone5.enable`.";
      }
    ];

    boot.kernelModules = ["focaltech-fp" "qseecomtee"];
    hardware.firmware = [pkgs.focal32-firmware];

    # The driver includes the FP5 sensor geometry and enrollment settings.
    # Without Android Gatekeeper, enrollment is authorized by fprintd's polkit
    # policy. Never grant desktop users direct access to the sensor.
    security.polkit.enable = true;
    services.udev.extraRules = ''
      SUBSYSTEM=="misc", KERNEL=="focaltech_fp", MODE:="0600", OWNER:="root", GROUP:="root"
      SUBSYSTEM=="tee", KERNEL=="tee0|teepriv0", MODE:="0600", OWNER:="root", GROUP:="root"
    '';

    services.fprintd = {
      enable = true;
      package = pkgs.fprintd.override {libfprint = pkgs.libfprint-fairphone-fp5;};
      # GDM has its own parallel fingerprint stack. Do not enable fingerprint
      # authentication for sudo, login or other PAM services by default.
      enablePam = false;
    };

    # Start the storage listeners and loader on demand, in that order. Each
    # notifies systemd when ready, so D-Bus activation cannot race setup.
    systemd.services = {
      ffsupplicant = {
        description = "Fairphone 5 fingerprint secure storage";
        after = ["systemd-modules-load.service"];
        serviceConfig =
          helperConfig
          // {
            ExecStart = "${tools}/bin/ffsupplicant --listener 8192 --listener 28672 --store /var/lib/ffsupplicant";
            DeviceAllow = helperConfig.DeviceAllow ++ ["/dev/bsg/0:0:0:49476 rw"];
            StateDirectory = "ffsupplicant";
            StateDirectoryMode = "0700";
          };
      };

      # Closing the session unloads focal32. Keep it open across fprintd's idle
      # exits, but stop it if the storage listeners go away.
      focal32-load = {
        description = "Load and hold the FocalTech fingerprint trusted application";
        bindsTo = ["ffsupplicant.service"];
        after = ["ffsupplicant.service"];
        serviceConfig =
          helperConfig
          // {
            ExecStart = "${tools}/bin/ftharness load --app focal32";
          };
      };

      fprintd = {
        bindsTo = ["focal32-load.service"];
        after = ["focal32-load.service"];
        serviceConfig.DeviceAllow = [
          "/dev/focaltech_fp rw"
          "/dev/tee0 rw"
        ];
      };
    };
  };
}
