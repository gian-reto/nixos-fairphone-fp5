{
  fetchFromGitHub,
  tqftpserv,
  xz,
}:
tqftpserv.overrideAttrs (finalAttrs: old: {
  # Version 1.3 handles the QCM6490 `/readonly/firmware/modem_pr/` prefix.
  version = "1.3";
  src = fetchFromGitHub {
    owner = "linux-msm";
    repo = "tqftpserv";
    tag = "v${finalAttrs.version}";
    hash = "sha256-p4LRrlylnRrP2HcFEtjBfRwJm7PWcDFOt4xjliSR9Wo=";
  };

  buildInputs = old.buildInputs ++ [xz];
  mesonFlags = ["-Dsystemd-unit-prefix=${placeholder "out"}/lib/systemd/system"];

  # Prefer the kernel's `firmware_class` path. If unset, fall back to the active
  # NixOS firmware tree rather than Nixpkgs' uncompressed-firmware path.
  postPatch = ''
    substituteInPlace translate.c \
      --replace-fail '"/lib/firmware/"' '"/run/current-system/firmware/"'
  '';
})
