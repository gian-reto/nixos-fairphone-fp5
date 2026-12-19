{
  imports = [
    (import ../gnome-mobile-common "gnome-mobile-51")
  ];

  nixpkgs.overlays = [
    (import ../../overlays/gnome-mobile-51)
  ];
}
