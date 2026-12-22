{
  fetchFromGitHub,
  lib,
  stdenv,
  systemdLibs,
}:
stdenv.mkDerivation {
  pname = "fp5-fingerprint-tools";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "marcusramberg";
    repo = "fp5-fingerprint-tools";
    rev = "d9320448e575c2e219b1100655d0465b09f58d92";
    hash = "sha256-JWwvcnRp+bX3d6qdvM82p4E3O9UNTfZ89xUk89Qu/Yg=";
  };

  patches = [
    ./service-readiness.patch
    ./verbose-request-dumps.patch
  ];

  buildInputs = [systemdLibs];

  # Build the two userspace helpers, not the TrustZone debug module.
  makeFlags = [
    "LDLIBS=-lsystemd"
    "PREFIX=$(out)"
  ];

  meta = {
    description = "QSEECOM fingerprint application loader and storage supplicant for Fairphone 5";
    homepage = "https://github.com/marcusramberg/fp5-fingerprint-tools";
    license = lib.licenses.gpl2Only;
    platforms = ["aarch64-linux"];
  };
}
