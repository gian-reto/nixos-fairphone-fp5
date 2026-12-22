{
  fetchFromGitHub,
  libfprint,
}:
# This fork adds discovery of device-tree described misc devices and the
# focaltechqsee driver. Nixpkgs already builds with `-Ddrivers=all`.
libfprint.overrideAttrs {
  version = "1.94.100-focaltech";

  src = fetchFromGitHub {
    owner = "marcusramberg";
    repo = "libfprint";
    rev = "e5912e8fc5f741d787746efcc9a7a70db45808fb";
    hash = "sha256-It402YbvPTYfE53kmCwkWRQcJ4lk/EJNWsz/9cFX8Ic=";
  };

  patches = [./cancellable-sensor-wait.patch];
}
