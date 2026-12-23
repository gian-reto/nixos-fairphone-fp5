{
  imports = [../desktop-common.nix];

  users.users.admin = {
    # The `sc-lock` touchscreen keypad accepts digits. Change this after first
    # login.
    initialPassword = "1234";
    extraGroups = ["feedbackd"];
  };

  system.stateVersion = "26.11";
}
