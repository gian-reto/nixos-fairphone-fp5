{
  fetchgit,
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "focal32-firmware";
  version = "2.5.3.0-cdf0f80-230614";

  src = fetchgit {
    url = "https://code.bas.es/marcus/fp5-fingerprint-firmware";
    rev = "6eecceae7b314d15006d211713806de507368cab";
    hash = "sha256-zmQ7YCtTM/2L9DkyQqFlsB9Iqszuu7i92k3EZzDn8Jg=";
  };

  dontBuild = true;

  # Unlike the DSP firmware, QSEECOM expects separate metadata and segments.
  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/lib/firmware" focal32.mdt focal32.b0{0..7}
    runHook postInstall
  '';

  meta = {
    description = "FocalTech fingerprint trusted application from the stock Fairphone 5 firmware";
    homepage = "https://code.bas.es/marcus/fp5-fingerprint-firmware";
    license = lib.licenses.unfree;
    platforms = ["aarch64-linux"];
  };
}
