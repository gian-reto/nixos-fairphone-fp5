{
  lib,
  stdenv,
  fetchzip,
  meson,
  ninja,
  pkg-config,
  alsa-lib,
  systemd,
  util-linux,
}:
stdenv.mkDerivation {
  pname = "dummystreamhack";
  version = "0-unstable-2026-10-20";

  src = fetchzip {
    url = "https://codeberg.org/valpackett/dummystreamhack/archive/6faaa6b8a98d4f6541c6e0358a790f1191acd387.tar.gz";
    hash = "sha256-jhmVEHalmOURBEt3S3aO03qYLWX5qOMdblFi8r3nd60=";
  };

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
  ];

  buildInputs = [alsa-lib];

  # The upstream wrapper checks /usr/bin/systemctl to detect systemd.
  postPatch = ''
    substituteInPlace dummystreamhack-wrapper \
      --replace-fail '/usr/bin/systemctl' '${systemd}/bin/systemctl' \
      --replace-fail 'systemctl --user' '${systemd}/bin/systemctl --user' \
      --replace-fail 'logger -t' '${lib.getExe' util-linux "logger"} -t'
  '';

  meta = {
    description = "Open ALSA hostless streams for Qualcomm voice calls";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
