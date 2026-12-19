{
  lib,
  pkgs,
  ...
}: {
  imports = [
    (import ../gnome-mobile-common "gnome-mobile-48")
  ];

  nixpkgs.overlays = [
    # Downgrade core GNOME packages first, then apply `gnome-mobile-48` overlay.
    (lib.composeManyExtensions [
      (import ../../overlays/gnome-48)
      (import ../../overlays/gnome-mobile-48)
    ])
  ];

  services.desktopManager.gnome = {
    # Mobile-specific GSettings overrides:
    # - Dynamic workspaces make more sense on mobile.
    # - Enable the experimental fractional scaling feature.
    extraGSettingsOverrides = ''
      [org.gnome.mutter]
      dynamic-workspaces=true
      experimental-features=['scale-monitor-framebuffer']
    '';

    extraGSettingsOverridePackages = [pkgs.mutter];
  };

  # GDM 48 needs a writable home directory; without it, GDM fails with
  # "Failed to set owner of /var/empty: Operation not permitted".
  users.users.gdm = {
    home = lib.mkForce "/run/gdm";
  };
  systemd.tmpfiles.rules = [
    # Create GDM runtime directory with proper permissions.
    "d /run/gdm 0755 gdm gdm -"
  ];
}
