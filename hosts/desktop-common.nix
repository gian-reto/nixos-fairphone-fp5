{pkgs, ...}: {
  hardware.fairphone5.enable = true;

  networking.hostName = "fairphone";

  # Enable experimental Nix features (flakes).
  nix.settings.experimental-features = ["nix-command" "flakes"];

  # Disable documentation (hides desktop icon).
  documentation.nixos.enable = false;

  environment.systemPackages = with pkgs; [
    gnome-software
    resources
    wl-clipboard
  ];

  # Enable Flatpak.
  services.flatpak.enable = true;
  systemd.services.flatpak-remote-add-flathub = {
    description = "Add Flathub repository for Flatpak";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.flatpak}/bin/flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo";
      # Restart on failure (e.g., network not actually connected yet).
      Restart = "on-failure";
      RestartSec = "30s";
      # Give up after 20 attempts to avoid infinite retries.
      StartLimitBurst = 20;
    };
  };

  # Enable Waydroid.
  virtualisation.waydroid.enable = true;

  users = {
    mutableUsers = true;
    users.admin = {
      isNormalUser = true;
      extraGroups = ["networkmanager" "video" "wheel"];
    };
  };
}
