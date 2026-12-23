{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.nixos-fairphone-fp5.springchick;

  suspendOnBattery = pkgs.writeShellScript "suspend-on-battery" ''
    onBattery=$(${pkgs.systemd}/bin/busctl --system get-property \
      org.freedesktop.UPower /org/freedesktop/UPower org.freedesktop.UPower OnBattery)
    if [ "$onBattery" = "b true" ]; then
      exec ${pkgs.systemd}/bin/systemctl --check-inhibitors=yes suspend
    fi
  '';
in {
  options.nixos-fairphone-fp5.springchick = {
    installDefaultApps = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the default phone applications and their account and file services.";
    };

    autoSuspend = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Suspend on battery power when the Springchick session is idle.";
      };

      timeout = lib.mkOption {
        type = lib.types.ints.positive;
        default = 300;
        description = "Idle time in seconds before checking whether to suspend.";
      };
    };
  };

  config = {
    programs.springchick = {
      enable = true;

      whitesur.enable = lib.mkDefault false;
      settings = {
        main = {
          dpi = lib.mkDefault 2.8;
          idle_blank_secs = lib.mkDefault 60;
          lock_on_blank = lib.mkDefault true;
          rotate_ui = lib.mkDefault true;
        };

        # Keep the built-in short press (toggle display) and screenshot chord.
        keybinds.binding = lib.mkBefore [
          {
            key = "XF86PowerOff";
            press = "long";
            action = "sleep";
          }
        ];

        # Throttled apps get less CPU in the background but are never frozen.
        resources.apps = {
          "org.gnome.Calls" = lib.mkDefault "ignore";
          "sm.puri.Chatty" = lib.mkDefault "throttle";
          "org.gnome.clocks" = lib.mkDefault "ignore";
        };
      };
    };

    networking.networkmanager.enable = lib.mkDefault true;
    services = {
      displayManager.defaultSession = lib.mkDefault "springchick";
      # Phoc and Stevia run only in the greeter. The session uses `sc-lock` and
      # `sc-osk`.
      displayManager.phrog = {
        enable = lib.mkDefault true;
        osk.package = lib.mkDefault pkgs.stevia;
        phocConfig = {
          core.xwayland = lib.mkDefault false;
          "output:DSI-1".scale = lib.mkDefault 3;
        };
      };

      logind.settings.Login = {
        HandlePowerKey = "ignore";
        HandlePowerKeyLongPress = "ignore";
      };
      upower.enable = lib.mkDefault true;
      power-profiles-daemon.enable = lib.mkDefault true;
      geoclue2 = {
        enable = lib.mkDefault true;
        enableDemoAgent = lib.mkDefault true;
      };

      gvfs.enable = lib.mkDefault cfg.installDefaultApps;
      gnome = {
        evolution-data-server.enable = lib.mkDefault cfg.installDefaultApps;
        gnome-online-accounts.enable = lib.mkDefault cfg.installDefaultApps;
      };
    };

    # Springchick handles blanking and locking, including before suspend.
    systemd.user.services.springchick-idle = lib.mkIf cfg.autoSuspend.enable {
      description = "Suspend the phone after inactivity on battery power";
      wantedBy = ["springchick.service"];
      after = ["springchick.service"];
      partOf = ["graphical-session.target"];
      serviceConfig = {
        ExecStart = "${pkgs.swayidle}/bin/swayidle -w timeout ${toString cfg.autoSuspend.timeout} ${suspendOnBattery}";
        Restart = "on-failure";
      };
    };

    programs.dconf = {
      enable = true;
      profiles.user.databases = [
        {
          settings = {
            "org/gnome/desktop/interface".color-scheme = "prefer-dark";
            "org/gnome/system/location".enabled = config.services.geoclue2.enable;
          };
        }
      ];
    };
    programs.feedbackd.enable = lib.mkDefault true;
    programs.calls.enable = lib.mkDefault cfg.installDefaultApps;

    # Springchick routes permission prompts to GTK rather than GNOME Shell.
    xdg.portal.extraPortals = [pkgs.xdg-desktop-portal-gtk];
    environment.sessionVariables.NIXOS_OZONE_WL = "1";
    environment.systemPackages = with pkgs;
      [adwaita-icon-theme]
      ++ lib.optionals cfg.installDefaultApps [
        chatty
        epiphany
        gnome-calendar
        gnome-clocks
        gnome-console
        gnome-contacts
        gnome-online-accounts-gtk
        loupe
        nautilus
        snapshot
      ];
  };
}
