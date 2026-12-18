libcamera:
libcamera.overrideAttrs (old: {
  # Register sensor helpers and static properties for the FP5 cameras.
  patches = (old.patches or []) ++ [
    ./0001-add-fp5-sensor-helpers.patch
    ./0002-add-fp5-sensor-properties.patch
  ];

  # Install the FP5 Simple-IPA tuning files from postmarketOS.
  postInstall = (old.postInstall or "") + ''
    install -Dm644 ${./tuning/s5kjn1.yaml} \
      "$out/share/libcamera/ipa/simple/s5kjn1.yaml"
    install -Dm644 ${./tuning/imx858.yaml} \
      "$out/share/libcamera/ipa/simple/imx858.yaml"
  '';
})
