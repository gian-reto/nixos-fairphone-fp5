# Nixpkgs overlay to add custom Fairphone 5 packages.
final: prev: {
  # Qualcomm firmware squasher to convert split `.mdt` (meta data table) firmware files
  # to monolithic `.mbn` (multi-binary) format. Note: This is a build-time tool that
  # runs during firmware preparation (not on the device).
  pil-squasher = final.callPackage ../../packages/pil-squasher {};

  # ALSA UCM2 profiles for the Fairphone 5 sound card.
  alsa-ucm-conf-fairphone-fp5 = final.callPackage ../../packages/alsa-ucm-conf-fairphone-fp5 {};

  # WirePlumber configuration for Qualcomm audio on Fairphone 5.
  wireplumber-config-fairphone-fp5 = final.callPackage ../../packages/wireplumber-config-fairphone-fp5 {};

  # Keep Qualcomm hostless RX/TX voice streams open during calls.
  dummystreamhack = final.callPackage ../../packages/dummystreamhack {};

  # Firmware package for Fairphone 5.
  firmware-fairphone-fp5 = final.callPackage ../../packages/firmware {};

  # Fingerprint sensor firmware, secure storage helpers and libfprint driver.
  focal32-firmware = final.callPackage ../../packages/focal32-firmware {};
  fp5-fingerprint-tools = final.callPackage ../../packages/fp5-fingerprint-tools {};
  libfprint-fairphone-fp5 = final.callPackage ../../packages/libfprint {inherit (prev) libfprint;};

  # Custom kernel package for Fairphone 5.
  kernel-fairphone-fp5 = final.callPackage ../../packages/kernel {};

  # U-Boot configured for the Fairphone 5.
  uboot-fairphone-fp5 = final.callPackage ../../packages/uboot {};

  # Libcamera with Fairphone 5 sensor metadata and tuning profiles.
  libcamera = import ../../packages/libcamera prev.libcamera;

  # TFTP server over QRTR for Qualcomm modems.
  tqftpserv = final.callPackage ../../packages/qrtr/tqftpserv.nix {inherit (prev) tqftpserv;};
}
