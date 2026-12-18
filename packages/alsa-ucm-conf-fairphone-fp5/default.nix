{
  fetchFromGitHub,
  dummystreamhack,
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "alsa-ucm-conf-fairphone-fp5";
  version = "a6a394a";

  src = fetchFromGitHub {
    owner = "sc7280-mainline";
    repo = "alsa-ucm-conf";
    rev = "a6a394a34767f113905af6d0626fb54ab9b5c5fb";
    hash = "sha256-S/asMJUZgs7W1b83AWGACXdBuEFsQJEnJwRaLiZ8ZGE=";
  };

  # UCM runs the wrapper from the audio service's restricted environment.
  postPatch = ''
    substituteInPlace ucm2/Fairphone/fp5/VoiceCall.conf \
      --replace-fail 'exec "dummystreamhack-wrapper ' 'exec "${dummystreamhack}/bin/dummystreamhack-wrapper '
  '';

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    # Install the complete UCM2 tree, including the Fairphone 5 profiles.
    mkdir -p "$out/share/alsa"
    cp -r ucm2 "$out/share/alsa/"

    # UCM2 resolves profiles by ALSA card long name. U-Boot's UEFI handoff
    # exposes SMBIOS/DMI data, so ALSA uses "fairphone-Fairphone5" instead of
    # "Fairphone 5".
    ln -s "Fairphone 5.conf" \
      "$out/share/alsa/ucm2/conf.d/qcm6490/fairphone-Fairphone5.conf"

    runHook postInstall
  '';

  meta = {
    description = "ALSA UCM2 profiles for Fairphone 5";
    longDescription = ''
      Device-specific ALSA Use Case Manager configuration for the Fairphone 5
      Qualcomm QCM6490 audio subsystem. Provides playback and microphone
      capture profiles derived from the sc7280-mainline ALSA configuration.
    '';
    homepage = "https://github.com/sc7280-mainline/alsa-ucm-conf";
    license = lib.licenses.bsd3;
    maintainers = [];
    platforms = lib.platforms.linux;
  };
}
