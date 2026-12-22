final: prev: let
  # Shell, Mutter and Settings Daemon are released together on `mobile-51`.
  version = "51.2.mobile.18";
  fetchMobile = args:
    prev.fetchFromGitLab (args
      // {
        domain = "gitlab.gnome.org";
        group = "World";
        owner = "MobileShell";
      });

  # GitLab source archives omit Git submodules and Meson wrap dependencies.
  # Shell and Settings Daemon use the same revision of GVC.
  gvc = prev.fetchFromGitLab {
    domain = "gitlab.gnome.org";
    owner = "GNOME";
    repo = "libgnome-volume-control";
    rev = "0a4eda0cdc2deb352bebc70ec697c42af46094e4";
    hash = "sha256-4s9S6m/rcroR38FSnLeWKZhnym4KROfibgRCjpGMKpY=";
  };

  gvdb = prev.fetchFromGitLab {
    domain = "gitlab.gnome.org";
    owner = "GNOME";
    repo = "gvdb";
    rev = "b54bc5da25127ef416858a3ad92e57159ff565b3";
    hash = "sha256-c56yOepnKPEYFcU1B1TrDl8ydU0JU+z6R8siAQP4d2A=";
  };

  libshew = prev.fetchFromGitLab {
    domain = "gitlab.gnome.org";
    owner = "GNOME";
    repo = "libshew";
    rev = "d16afc40412b565d2bbecf80335f54a19a978009";
    hash = "sha256-qjBnIoCX+mXWDHQ7XBP7PCAoK2loMrLdhdkmZGfPnCA=";
  };
in {
  # Override the standard attribute so NixOS also runs the mobile daemons.
  gnome-settings-daemon = prev.gnome-settings-daemon.overrideAttrs (old: {
    inherit version;
    src = fetchMobile {
      repo = "gnome-settings-daemon-mobile";
      rev = "7108a8976c5b24fd82e26d40f53585adff63cd03";
      hash = "sha256-8wwEtN3b4FnwT4OIyiURXx4pqBmuPWVY5w0kBVf5m2k=";
    };

    postPatch =
      old.postPatch
      + ''
        mkdir -p subprojects/gvc
        cp -R ${gvc}/. subprojects/gvc/
      '';
  });

  mutter = prev.mutter.overrideAttrs (old: {
    inherit version;
    src = fetchMobile {
      repo = "mutter-mobile";
      rev = "bc9fd2773f7ceb0b2d7a45c93fb4adca4de0f254";
      hash = "sha256-mP7P8f6HPylmTP3SjVNmsdhvTNZBPbMrgsbR9XyhlMs=";
    };

    # Expose the display power state used by the Shell screen shield below.
    patches = old.patches ++ [./patches/mutter-expose-power-saving.patch];

    # Shell checks Mutter's exact version. Have Mutter check Settings Daemon
    # too.
    mesonFlags = old.mesonFlags ++ ["-Dgsd_lockstep=true"];
    postPatch =
      old.postPatch
      + ''
        cp -R ${gvdb} subprojects/gvdb
      '';
  });

  gnome-shell = prev.gnome-shell.overrideAttrs (old: {
    inherit version;
    src = fetchMobile {
      repo = "gnome-shell-mobile";
      rev = "2eb0d8ebd49f9df86d131dc298f80b939a0c029f";
      hash = "sha256-Q0M1amo6bery42ztU6/uzklXHk1EobAoZAj/Rz/nebE=";
    };

    patches =
      old.patches
      ++ [
        # Functionality improvements and bug fixes.
        ./patches/fix-gdm-unlock-signals.patch
        ./patches/fix-power-button-wake.patch
        ./patches/fix-screen-shield-power-save.patch
        ./patches/resize-phone-windows-for-keyboard.patch

        # UI
        ./patches/fp5-panel-height.patch
        ./patches/improve-phone-app-grid.patch
        ./patches/improve-phone-workspace-swipes.patch
        ./patches/match-gesture-bar-colors.patch
        ./patches/show-only-phone-favorites.patch
      ];

    # Nixpkgs patches libshew's GIR installation path during the patch phase.
    prePatch = ''
      cp -R ${libshew} subprojects/libshew
      chmod -R u+w subprojects/libshew
      cp -R ${gvc} subprojects/gvc
    '';

    # Unlike the release tarball, the Git tree has no pregenerated stylesheets.
    postPatch = prev.lib.replaceString "rm data/theme/" "rm -f data/theme/" old.postPatch;

    # `js/misc/modemManager.js` imports the ModemManager typelib at runtime.
    buildInputs = old.buildInputs ++ [final.modemmanager];

    # The mobile Shell override sets power-button-action to 'toggle-blank'.
    # Compile it alongside the mobile Settings Daemon schema and its enums.
    preInstall =
      old.preInstall
      + ''
        cp ${final.glib.getSchemaPath final.gnome-settings-daemon}/org.gnome.settings-daemon.{enums,plugins.power.gschema}.xml "$schemadir/"
      '';

    postFixup =
      old.postFixup
      + ''
        wrapGApp $out/share/gnome-shell/org.gnome.Shell.SensorDaemon
      '';
  });
}
