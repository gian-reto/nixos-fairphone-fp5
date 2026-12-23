# NixOS module for Qualcomm modem support on Fairphone 5.
#
# The modem gets firmware over QRTR (`tqftpserv`) and access to its calibration
# partitions through `rmtfs`. `msm-modem` selects the SIM before ModemManager
# starts, and `81voltd` handles IMS data requests from the modem.
{
  config,
  lib,
  pkgs,
  ...
}: let
  fp5 = config.hardware.fairphone5;
  cfg = fp5.modem;
in {
  options.hardware.fairphone5.modem = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = fp5.enable;
      defaultText = lib.literalExpression "config.hardware.fairphone5.enable";
      description = ''
        Enable Qualcomm modem support for Fairphone 5.

        This sets up the necessary userspace services to manage the QDM5577 modem.
      '';
    };

    verbose = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Log firmware requests, remote filesystem activity and IMS data service
        messages. This can produce a large volume of journal entries.
      '';
    };

    quickSuspendResume = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Enable ModemManager's --test-quick-suspend-resume for better power management.

        When enabled, ModemManager will use quick suspend/resume functionality,
        which improves power management on Qualcomm devices. This is recommended
        by PostmarketOS for Qualcomm modems. Some users might want to disable this
        if it causes stability issues.
      '';
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.enable || fp5.enable;
          message = "`hardware.fairphone5.modem.enable` requires `hardware.fairphone5.enable`.";
        }
      ];
    }
    (lib.mkIf (fp5.enable && cfg.enable) {
      environment.systemPackages = with pkgs; [
        libqmi
        qrtr
        rmtfs
        tqftpserv
      ];

      networking.modemmanager.enable = true;

      # Use the upstream units. The kernel provides both QRTR name service and
      # protection domain mapping. Do not populate TFTP storage from Android
      # persist.
      systemd.packages = with pkgs; [
        _81voltd
        msm-modem
        rmtfs
        tqftpserv
      ];
      services.udev.packages = [pkgs.rmtfs];

      systemd.services = {
        tqftpserv = {
          wantedBy = ["multi-user.target"];
          serviceConfig = {
            StateDirectoryMode = "0700";
            ExecStart = lib.mkIf cfg.verbose [
              ""
              "${pkgs.tqftpserv}/bin/tqftpserv -d"
            ];
          };
        };

        # Keep the upstream read-only shadow buffers for the modem partitions.
        rmtfs = {
          wantedBy = ["multi-user.target"];
          serviceConfig.ExecStart = lib.mkIf cfg.verbose [
            ""
            "${pkgs.rmtfs}/bin/rmtfs -r -P -s -v"
          ];
        };

        # Upstream waits for the modem and SIM, then selects the first USIM. Its
        # unit already requires rmtfs and runs before ModemManager.
        msm-modem-uim-selection = {
          wantedBy = ["ModemManager.service"];
          after = ["tqftpserv.service"];
          requires = ["tqftpserv.service"];
          serviceConfig.RemainAfterExit = true;
        };

        ModemManager = lib.mkMerge [
          {
            serviceConfig.ExecStart = lib.mkIf cfg.quickSuspendResume [
              ""
              "${config.networking.modemmanager.package}/sbin/ModemManager --test-quick-suspend-resume"
            ];
          }
          # Follow NetworkManager restarts on any desktop that uses it.
          (lib.mkIf config.networking.networkmanager.enable {
            aliases = ["dbus-org.freedesktop.ModemManager1.service"];
            wantedBy = ["NetworkManager.service"];
            partOf = ["NetworkManager.service"];
            after = ["NetworkManager.service"];
          })
        ];

        "81voltd" = {
          wantedBy = ["multi-user.target"];
          wants = ["ModemManager.service"];
          after = ["ModemManager.service"];
          environment.G_MESSAGES_DEBUG = lib.mkIf cfg.verbose "all";
          serviceConfig = {
            Restart = "on-failure";
            RestartSec = "5";
          };
        };
      };
    })
  ];
}
