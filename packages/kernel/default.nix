{
  fetchFromGitHub,
  lib,
  linuxKernel,
  runCommand,
  stdenv,
  withFingerprint ? false,
  ...
}: let
  # Note: Keep this in sync with the Makefile in the pinned
  # https://github.com/sc7280-mainline/linux source.
  kernelVersion = "7.3.0";

  # Kernel source from https://github.com/sc7280-mainline/linux.
  kernelSrc = fetchFromGitHub {
    owner = "sc7280-mainline";
    repo = "linux";
    # Note: Update the `kernelVersion` above when updating this revision.
    rev = "1b3c9b318bdc8f8a8f0c54356b2d6f6123714253";
    hash = "sha256-cdx7sVnslqeG0nouwecV/OnTs7Sf6Z4KZTkoSAfoVf0=";
  };

  # Upstream postmarketOS configuration for the SC7280 device, see:
  # https://gitlab.postmarketos.org/postmarketOS/pmaports/-/blob/main/device/community/linux-postmarketos-qcom-sc7280/config-postmarketos-qcom-sc7280.aarch64.
  pmosConfigFile = builtins.fetchurl {
    url = "https://gitlab.postmarketos.org/postmarketOS/pmaports/-/raw/12ce8b8b6a3eba6f63197b8a7d27442a84eaa98c/device/community/linux-postmarketos-qcom-sc7280/config-postmarketos-qcom-sc7280.aarch64";
    sha256 = "03zbrfd8vza1r11kddmfl87gfi9fdgdakn1hnzzcl97vhsahbiqr";
  };

  # Parse enabled module and built-in options in the same format as nixpkgs.
  parseConfig = content: let
    parseLine = line: let
      match = builtins.match "(CONFIG_[^=]+)=([ym])" line;
    in
      lib.optional (match != null) {
        name = builtins.elemAt match 0;
        value = builtins.elemAt match 1;
      };
  in
    builtins.listToAttrs (lib.concatMap parseLine (lib.splitString "\n" content));

  pmosConfig = parseConfig (builtins.readFile pmosConfigFile);

  # Overrides to the postmarketOS SC7280 base configuration.
  configOverrides =
    {
      # NixOS compatibility.
      #
      # Required by NixOS assertions.
      DMIID = "y";

      # USB serial console support.
      #
      # Enables console output through the USB serial gadget.
      U_SERIAL_CONSOLE = "y";
      # Enables the USB serial gadget driver.
      USB_G_SERIAL = "y";

      # NixOS firewall support.
      #
      # Enables packet-type matching.
      NETFILTER_XT_MATCH_PKTTYPE = "m";
      # Enables rate limiting.
      NETFILTER_XT_MATCH_LIMIT = "m";
      # Enables recent-connection tracking.
      NETFILTER_XT_MATCH_RECENT = "m";
      # Enables connection-state matching.
      NETFILTER_XT_MATCH_STATE = "m";
      # Enables firewall logging.
      NETFILTER_XT_TARGET_LOG = "m";

      # Misc. features.
      #
      # Required by Waydroid.
      ANDROID_BINDERFS = "y";
      # Enables DisplayPort Alt Mode negotiation.
      TYPEC_DP_ALTMODE = "y";
    }
    // lib.optionalAttrs withFingerprint {
      # Sensor GPIOs and the TrustZone interface that owns the SPI bus.
      MISC_FOCALTECH_FP = "m";
      TEE_QSEECOM = "m";
    };

  overrideLines =
    lib.mapAttrsToList (
      name: value:
        if value == "n"
        then "# CONFIG_${name} is not set"
        else "CONFIG_${name}=${value}"
    )
    configOverrides;

  # Build-time configuration consumed by the kernel build. The complete postmarketOS
  # config is preserved, and our overrides are appended before `make oldconfig`.
  configfile = runCommand "kernel-config" {} ''
    cat ${pmosConfigFile} > $out
    cat >> $out <<'EOF'
    ${lib.concatStringsSep "\n" overrideLines}
    EOF
  '';

  # Evaluation-time configuration metadata consumed by nixpkgs. This y/m/n summary
  # mirrors the build-time config without realizing and parsing `configfile`.
  mergedConfig =
    pmosConfig
    // lib.mapAttrs' (name: value: lib.nameValuePair "CONFIG_${name}" value) configOverrides;
in
  linuxKernel.manualConfig {
    inherit configfile lib;

    config = mergedConfig;
    features.efiBootStub = true;
    kernelPatches =
      [
        {
          name = "hci-qca-drop-unused-event";
          patch = ./patches/hci-qca-drop-unused-event.patch;
        }
        {
          # Report the FP5 sensors' native and active pixel-array geometry so
          # libcamera can derive crop and binning relationships correctly.
          name = "media-fp5-sensor-crop-selection";
          patch = ./patches/media-fp5-sensor-crop-selection.patch;
        }
        {
          # Enable IMX858 MCLK before releasing reset and wait for the sensor to
          # start, preventing I2C bus hangs after runtime power cycles.
          name = "media-imx858-power-on-ordering";
          patch = ./patches/media-imx858-power-on-ordering.patch;
        }
        {
          # Let USB-C Alt Mode switch the QMP Combo PHY to four-lane DisplayPort
          # and expose all four fixed DP lanes for the Fairphone 5.
          name = "dts-kodiak-4lane-dp-mode-switch";
          patch = ./patches/dts-kodiak-4lane-dp-mode-switch.patch;
        }
        {
          # Retry dual-display resource allocation without a DSPP when the sole
          # hardware color-processing block is unavailable.
          name = "dpu-dspp-reservation-fallback";
          patch = ./patches/dpu-dspp-reservation-fallback.patch;
        }
      ]
      ++ lib.optionals withFingerprint [
        # QSEECOM registers its userspace TEE independently of the SCM allowlist
        # for in-kernel clients. The FP5 does not need to enable those clients.
        {
          name = "tee-qseecom-driver";
          patch = ./patches/tee-qseecom-driver.patch;
        }
        # The focal32 application needs aligned responses and returns some results
        # in the original request buffer.
        {
          name = "tee-qseecom-align-response";
          patch = ./patches/tee-qseecom-align-response.patch;
        }
        {
          name = "tee-qseecom-request-writeback";
          patch = ./patches/tee-qseecom-request-writeback.patch;
        }
        {
          name = "misc-focaltech-fp-driver";
          patch = ./patches/misc-focaltech-fp-driver.patch;
        }
        {
          name = "dts-fp5-fingerprint-sensor";
          patch = ./patches/dts-fp5-fingerprint-sensor.patch;
        }
      ];
    modDirVersion = kernelVersion;
    src = kernelSrc;
    # Produce the compressed EFI application loaded by systemd-boot.
    target = "vmlinuz.efi";
    stdenv = stdenv.override {
      hostPlatform =
        stdenv.hostPlatform
        // {
          linux-kernel =
            stdenv.hostPlatform.linux-kernel
            // {
              target = "vmlinuz.efi";
              installTarget = "zinstall";
            };
        };
    };
    version = kernelVersion;
  }
