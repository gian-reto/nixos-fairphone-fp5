{
  config,
  lib,
  pkgs,
  ...
}: let
  fp5 = config.hardware.fairphone5;
  cfg = fp5.qbootctl;
in {
  options.hardware.fairphone5.qbootctl.enable = lib.mkOption {
    type = lib.types.bool;
    default = fp5.enable;
    defaultText = lib.literalExpression "config.hardware.fairphone5.enable";
    description = ''
      Enable marking the current A/B boot slot as successful at boot via
      qbootctl, preventing the slot from being marked unbootable.
    '';
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.enable || fp5.enable;
          message = "`hardware.fairphone5.qbootctl.enable` requires `hardware.fairphone5.enable`.";
        }
      ];
    }
    (lib.mkIf (fp5.enable && cfg.enable) {
      environment.systemPackages = [pkgs.qbootctl];

      systemd.services.qbootctl-mark-boot-successful = {
        description = "Mark current A/B slot as successfully booted";
        wantedBy = ["multi-user.target"];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.qbootctl}/bin/qbootctl -m";
        };
      };
    })
  ];
}
