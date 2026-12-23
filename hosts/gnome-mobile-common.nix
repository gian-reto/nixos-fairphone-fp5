{pkgs, ...}: {
  imports = [./desktop-common.nix];

  environment.systemPackages = [pkgs.gnomeExtensions.app-hider];

  # For testing only. Change with passwd after first login.
  users.users.admin.initialPassword = "admin";
}
