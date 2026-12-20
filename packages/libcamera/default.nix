libcamera:
libcamera.overrideAttrs (old: {
  # Register sensor helpers and static properties for the FP5 cameras.
  patches =
    (old.patches or [])
    ++ [
      ./0001-add-fp5-sensor-helpers.patch
      ./0002-add-fp5-sensor-properties.patch
    ];

  # Install the FP5 tuning files from postmarketOS for the SoftISP IPA.
  postInstall =
    (old.postInstall or "")
    + ''
      install -Dm644 ${./tuning/s5kjn1.yaml} \
        "$out/share/libcamera/ipa/softisp/s5kjn1.yaml"
      install -Dm644 ${./tuning/imx858.yaml} \
        "$out/share/libcamera/ipa/softisp/imx858.yaml"
    '';
})
