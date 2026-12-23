# NixOS on Fairphone 5

This repository aims to port NixOS to the Fairphone 5, a modular and sustainable smartphone. The goal is to provide a fully functional NixOS system that can run on the Fairphone 5, and to support as many of its hardware features as possible.

The Fairphone 5 uses a Qualcomm QCM6490 SoC, which is based on the ARM architecture and is very similar to the Qualcomm SC7280 SoC found in various other devices. This repository builds on existing work by the amazing PostmarketOS community, mainly their work on porting the Linux kernel and other essential components to the Fairphone 5. For more information regarding the status of the port, see the [Fairphone 5 page](<https://wiki.postmarketos.org/wiki/Fairphone_5_(fairphone-fp5)>) in the PostmarketOS Wiki.

<div align="center">
   <img src="./.docs/picture-gnome-mobile-1.jpeg" alt="Home screen on Fairphone 5 running NixOS with GNOME Mobile" width="300" hspace="10" vspace="10" />
   <img src="./.docs/picture-gnome-mobile-2.jpeg" alt="Terminal on Fairphone 5 running NixOS with GNOME Mobile" width="300" hspace="10" vspace="10" />
</div>

## Current Status

- Kernel: 7.3.0 ([`sc7280-mainline/linux@1b3c9b3`](https://github.com/sc7280-mainline/linux/commit/1b3c9b318bdc8f8a8f0c54356b2d6f6123714253))

### Supported Hardware

- Audio: Works (speaker and microphone)
- Battery: Works
- Bluetooth: Works (with audio support)
- Camera: Selfie and wide-angle cameras work (quality is not amazing)
- Cellular modem: Works
- Flashlight: Works
- GPS: Works
- Screen: Works
- Sensors: All tested ones work (accelerometer, ambient light)
- Touchscreen: Works
- Wi-Fi: Works

Additional details will be added here as development progresses.

Note: Hardware was tested using the GNOME Mobile builds. When using the minimal images, the device boots up and the screen works, but the device has to be controlled remotely over USB Serial or SSH, because there is no virtual keyboard (and thus no way to log in on the device itself).

## Getting Started

> [!CAUTION]
> Cross-compilation is currently not supported, so you need to build the images on an `aarch64-linux` NixOS host. However, because Nix has excellent support for remote builders, you can also delegate the build to a remote aarch64 builder (more info can be found further down below).

**Prerequisites:**

- A Fairphone 5 device, obviously :)
- The device must have an unlocked bootloader. Follow the instructions on the [Fairphone 5 page](<https://wiki.postmarketos.org/wiki/Fairphone_5_(fairphone-fp5)>) in the PostmarketOS Wiki if you haven't done this yet.
- An `aarch64-linux` NixOS host to build the images. Other distributions that have Nix installed may also work, but have not been tested. Alternatively, you can use a remote builder from any Nix-enabled system.

**Optional: Set up Remote Builder**

I recommend using [nixbuild.net](https://nixbuild.net) as a remote builder. It's pretty easy to set up, works well in my testing, and they provide the necessary `aarch64-linux` builders. The builds of each derivation are even cached, so subsequent builds are usually pretty fast!

First, set up an account, add your SSH public key to the service as described in their [getting started guide](https://docs.nixbuild.net/getting-started/#getting-started). Note: You don't need to set their server as a builder for your entire NixOS configuration as described in their guide (section "Quick NixOS Configuration"); you can simply set the `programs.ssh.extraConfig` and `programs.ssh.knownHosts` options in your config as described in their guide, and ignore the `nix.distributedBuilds` and `nix.buildMachines` options. This way, you can use the remote builder on-demand as needed.

Verify whether you are able to connect to their server via SSH:

```sh
sudo ssh eu.nixbuild.net shell
```

If you're able to connect, you're ready to use the remote builder to build your images.

### Add Module to your NixOS Configuration

Choose one Fairphone module: `nixosModules.gnome-mobile` (the default), [`nixosModules.springchick`](#springchick), or `nixosModules.minimal` for a system without a desktop. All three include the hardware configuration.

`nixosModules.gnome-mobile` and `nixosModules.default` follow the latest GNOME Mobile version (currently 51). To pin version 51, import `nixosModules.gnome-mobile-51` instead. All three GNOME entry points use the settings under `nixos-fairphone-fp5.gnome-mobile-51`.

If you want to use NixOS on your own Fairphone 5, the example configurations provided by this repository will probably not be sufficient. Add the Fairphone 5 module to your own configuration and expose the two image artifacts (for the initial flash) like this:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-fairphone-fp5.url = "github:gian-reto/nixos-fairphone-fp5";
  };

  outputs = { self, nixpkgs, nixos-fairphone-fp5, ... }: {
    nixosConfigurations.my-fairphone = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        # Import the Fairphone 5 NixOS module.
        nixos-fairphone-fp5.nixosModules.default

        # Activate the device-specific hardware configuration.
        { hardware.fairphone5.enable = true; }

        # Import your own custom configuration.
        ./hosts/my-fairphone/default.nix
      ];
    };

    # Use the `mkUbootImage` and `mkDiskImage` functions provided by this flake to be able to build
    # boot and rootfs images from your custom configuration, so you can easily flash the first
    # generation of your configuration to your Fairphone 5 using `fastboot`.
    packages.aarch64-linux =
      let
        pkgs = nixpkgs.legacyPackages.aarch64-linux;
      in {
        # U-Boot image for an Android boot slot.
        uboot-image = nixos-fairphone-fp5.lib.mkUbootImage pkgs;

        # Nested GPT image containing the ESP and your complete NixOS system.
        disk-image = nixos-fairphone-fp5.lib.mkDiskImage
          self.nixosConfigurations.my-fairphone;
      };
  };
}
```

### Springchick

To use [Springchick](https://code.bas.es/marcus/springchick), replace `nixosModules.default` in the example above with `nixosModules.springchick`. Keep `hardware.fairphone5.enable = true;` and add your user to the `networkmanager`, `video` and `feedbackd` groups.

**Use a numeric account password for touchscreen unlock.** Phrog asks for your account password at login. Springchick's lock screen uses the same password, but its touch keypad only accepts digits. On an existing installation, change your password with `passwd` before switching. You can also [enroll a fingerprint](#fingerprint-reader).

The screen locks after 60 seconds of inactivity. On battery power the session requests suspend after five minutes. To change these defaults or keep another app running in the background:

```nix
{
  programs.springchick.settings = {
    main.idle_blank_secs = 90;
    resources.apps."org.signal.Signal" = "throttle"; # Limit CPU use without freezing.
  };
  nixos-fairphone-fp5.springchick.autoSuspend.timeout = 600;
}
```

Use **Online Accounts** to set up accounts for Contacts, Calendar and compatible mail apps. To supply your own apps instead, set `nixos-fairphone-fp5.springchick.installDefaultApps = false;`. The default apps include Chatty, which currently requires `"olm-3.2.16"` in `nixpkgs.config.permittedInsecurePackages`.

### Build and Flash Images

> [!CAUTION]
> Flashing the image permanently erases everything in `userdata`, including Android apps, files, and settings. Back up anything you need before continuing.

> [!TIP]
> If you use remote builders, I recommend configuring Nix to always use remote builders by default on your Fairphone. This way, you don't have to rebuild locally on your phone when running `nixos-rebuild boot` or `nixos-rebuild switch`. Otherwise, builds might take a very long time or even fail due to insufficient resources.

1. Build both images from the configuration shown above:

   ```sh
   nix build .#packages.aarch64-linux.uboot-image --out-link result-uboot
   nix build .#packages.aarch64-linux.disk-image --out-link result-disk
   ```

   To delegate your configuration's builds to nixbuild.net, run:

   ```sh
   nix build .#packages.aarch64-linux.uboot-image --out-link result-uboot --max-jobs 0 --builders "ssh://eu.nixbuild.net aarch64-linux - 100 1 big-parallel,benchmark" --option builders-use-substitutes true
   nix build .#packages.aarch64-linux.disk-image --out-link result-disk --max-jobs 0 --builders "ssh://eu.nixbuild.net aarch64-linux - 100 1 big-parallel,benchmark" --option builders-use-substitutes true
   ```

2. Turn off the phone, then hold Volume Down and Power until the fastboot screen appears.
3. Connect the phone to the build host over USB-C.
4. From the directory containing `result-uboot` and `result-disk`, start a shell containing the fastboot tools:

   ```sh
   nix shell nixpkgs#android-tools
   ```

5. Flash the images and reboot:

   ```sh
   fastboot flash boot result-uboot
   fastboot erase dtbo
   fastboot flash userdata result-disk/image.raw
   fastboot reboot
   ```

The first boot may take a while while the root filesystem expands to the available space.

> [!IMPORTANT]
> When booting NixOS, the display will show various artifacts, and the screen will be black for a brief moment. This is expected behavior and doesn't mean something is wrong. Just wait a bit until the device has fully booted and the login prompt or screen appears.

### Restore Android

> [!CAUTION]
> Reinstalling Android erases NixOS and everything in `userdata`. It cannot recover previous Android user data.

Reinstall Fairphone OS using Fairphone's [official manual installation instructions](https://support.fairphone.com/hc/en-us/articles/18896094650513-How-to-manually-install-Android-on-your-Fairphone).

## Advanced Usage

In some advanced use cases, you might want to change the process of building the images, or do other customizations. In that case, you can use the `fairphone-fp5` overlay provided by this flake directly, which allows you to use the included packages in the way you want.

```nix
{
  inputs.nixos-fairphone-fp5.url = "github:gian-reto/nixos-fairphone-fp5";

  outputs = { nixpkgs, nixos-fairphone-fp5, ... }: {
    nixosConfigurations.my-fairphone = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        {
          nixpkgs.overlays = [ nixos-fairphone-fp5.overlays.default ];

          # Now you have access to all Fairphone packages:
          # pkgs.kernel-fairphone-fp5
          # pkgs.firmware-fairphone-fp5
          # pkgs.uboot-fairphone-fp5
          # pkgs.tqftpserv
        }
        # Your custom configuration...
      ];
    };
  };
}
```

### Fingerprint Reader

You can enable the power-button fingerprint reader with any Fairphone module. Add this to your host configuration, allow the unfree [focal32 firmware](https://code.bas.es/marcus/fp5-fingerprint-firmware) (`focal32-firmware`) in Nixpkgs, then rebuild and reboot:

```nix
{
  hardware.fairphone5 = {
    enable = true;

    fingerprint.enable = true;
  };
}
```

**Enroll a finger** in **Fingerprints** on Springchick or **GNOME Settings → System → Users → Fingerprint Login** on GNOME. Alternatively, run these commands on the phone as your normal user:

```sh
fprintd-enroll -f right-thumb
fprintd-verify -f right-thumb
```

Touch and lift your thumb repeatedly, varying the angle slightly, until you see `enroll-completed`. Verification should return `verify-match`. On a console without a graphical authentication prompt, use `sudo fprintd-enroll -f right-thumb "$USER"` to enroll for your own account.

**Choose where to use fingerprints.** GNOME with GDM and Springchick's lock screen need no extra configuration. Springchick still requires a password at initial login. For other login managers or screen lockers, set `security.pam.services.<name>.fprintAuth = true;` using their PAM service name. To enable fingerprints for `sudo` on any desktop or console, add:

```nix
security.pam.services.sudo.fprintAuth = true;
```

Only touch the reader for a prompt you initiated. Keep a working password. To remove all your fingerprints, run `fprintd-delete "$USER"` before disabling the reader. Rolling back NixOS does not undo enrollment.

## Development & Contribution

The example configurations in `./hosts` share the same `uboot-image`. Choose one of the following disk images for the initial flash:

| Package                      | Desktop                                  |
| ---------------------------- | ---------------------------------------- |
| `disk-image-minimal`         | No graphical desktop                     |
| `disk-image-gnome-mobile`    | Latest GNOME Mobile image (currently 51) |
| `disk-image-gnome-mobile-51` | GNOME Mobile 51                          |
| `disk-image-springchick`     | Springchick                              |

The unversioned image follows the same GNOME Mobile version as `nixosModules.gnome-mobile` and `nixosModules.default`. To build the default image:

```sh
nix build .#packages.aarch64-linux.disk-image-gnome-mobile -o result-disk
```

Log in as `admin`. The example password is `1234` on Springchick and `admin` on the other images. **Change it immediately** with `passwd`.

At the moment, the development process is mostly done by changing code, building new images, and then testing them on the device. This can be quite tedious, as the build times are relatively long (even with a remote builder), but for now this is the best way to make sure everything works as expected on the actual hardware.

### AI

The development in this repository is partially assisted by AI tools. Contributions made with the help of AI are welcome, provided that they are reviewed and tested by human contributors to ensure quality and correctness.

Coding agents must adhere to the instructions and guidelines outlined in [AGENTS.md](AGENTS.md) when working in this repository.

## Thanks

- Huge thanks to the PostmarketOS community for their incredible work on porting Linux to the Fairphone 5 (especially to Luca Weiss, the main maintainer of the Fairphone ports) and other devices. Their efforts have laid the groundwork for this NixOS port, and their documentation and resources have been invaluable throughout the development process.
- Special thanks to [Marcus Ramberg](https://github.com/marcusramberg) for his extensive work on his [NixOS Fairphone 5 fork](https://github.com/marcusramberg/nixos-fairphone-fp5), which provided valuable implementations for many of this project's improvements (U-Boot, speaker and microphone support, light sensor and camera improvements, etc.).
- This port was also inspired by [MatthewCroughan/nixos-qcm6490](https://github.com/MatthewCroughan/nixos-qcm6490), which is an attempt to port NixOS to the SHIFTphone 8 (otter), which uses the same SoC as the Fairphone 5. Not sure if the port was successful, but the code was still an invaluable reference. Thanks, Matthew!
- [chuangzhu/nixpkgs-gnome-mobile](https://github.com/chuangzhu/nixpkgs-gnome-mobile) was an invaluable resource for getting GNOME Mobile to work on NixOS.
