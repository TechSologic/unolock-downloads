# UnoLock Downloads

Browse [node builds](builds/node/) or [gateway builds](builds/gateway/).

**Internal build 2.0.41.20261216** contains UnoLock Federated Node 2.0.41 on Flatcar 4757.2.5 for x86-64. The node and recovery worker images are signed. The five downloads have SHA-256 checksums. The manifest and Reflash ISO are unsigned. [Release notes](builds/node/2.0.41.20261216/RELEASE-NOTES.md) · [Checksum manifest](builds/node/2.0.41.20261216/SHA256SUMS)

If you clone this repository, run `git lfs pull` from the checkout to retrieve the binaries.

## Reflash boot USB update for FAT32

[Download the Reflash ISO](https://github.com/TechSologic/unolock-downloads/raw/main/builds/reflash/20261217-7bf4397/reflash-amd64.hybrid.iso) · [SHA-256](builds/reflash/20261217-7bf4397/reflash-amd64.hybrid.iso.sha256) · [Build files](builds/reflash/20261217-7bf4397/) · [Source commit](https://github.com/TechSologic/reflash/commit/7bf4397c3ae6e84a690b28e14a0fcdfc58697670)

This **unsigned development build** adds FAT32 appliance drive support. Keep your existing appliance files. Verify the ISO checksum and [write the ISO in DD mode](https://github.com/TechSologic/reflash/blob/7bf4397c3ae6e84a690b28e14a0fcdfc58697670/README.md#create-a-bootable-usb) to a spare **boot USB**. This erases the selected stick. Disconnect the appliance drive before flashing.

FAT32 limits each file to less than 4 GiB. The UnoLock virtual disk starts small on the drive and grows as the guest writes. Use NTFS or ext4 if the disk file may reach 4 GiB.

## Virtual machines

Choose one image for your VM. The OVA includes both container images. The standalone VMDK, QCOW2 and USB appliance need access to Docker Hub on first boot to download them.

| Installation | Download | SHA-256 | How to use it |
| --- | --- | --- | --- |
| VirtualBox | [OVA](builds/node/2.0.41.20261216/unolock-flatcar-amd64.ova) | [Checksum](builds/node/2.0.41.20261216/unolock-flatcar-amd64.ova.sha256) | Import the appliance with **File → Import Appliance**. |
| EFI virtual machine | [VMDK](builds/node/2.0.41.20261216/unolock-flatcar-amd64.vmdk) | [Checksum](builds/node/2.0.41.20261216/unolock-flatcar-amd64.vmdk.sha256) | Attach the disk as the VM’s boot drive. |
| QEMU/KVM | [QCOW2](builds/node/2.0.41.20261216/unolock-flatcar-amd64.qcow2) | [Checksum](builds/node/2.0.41.20261216/unolock-flatcar-amd64.qcow2.sha256) | Attach the disk to an EFI VM as its boot drive. |

## Portable USB installation

Reflash Security Host boots the PC from one USB stick and runs the UnoLock appliance from a second drive. Download both files from the same build and verify them before preparing the drives. [Reflash downloads](builds/node/2.0.41.20261216/reflash) · [Reflash operator guide](https://github.com/TechSologic/reflash#quick-start)

| Drive | Download | SHA-256 | How to use it |
| --- | --- | --- | --- |
| Boot USB | [Reflash host ISO](builds/node/2.0.41.20261216/reflash/reflash-amd64.hybrid.iso) | [Checksum](builds/node/2.0.41.20261216/reflash/reflash-amd64.hybrid.iso.sha256) | Flash the ISO to a spare USB stick in direct-write (DD) mode. This erases the stick. |
| Appliance drive | [Appliance ZIP](builds/node/2.0.41.20261216/reflash/unolock-flatcar-appliance-usb.zip) | [Checksum](builds/node/2.0.41.20261216/reflash/unolock-flatcar-appliance-usb.zip.sha256) | Extract the QCOW2, XML and firmware variables file to the root of a separate NTFS or ext4 drive. Keep their original names. |

The ZIP sizes guest RAM automatically at boot, with a 4 GiB minimum, a 32 GiB maximum and 1 GiB reserved from available memory for the host and QEMU. [Guest RAM settings](https://github.com/TechSologic/reflash#size-guest-ram-automatically)

The QCOW2 starts at 20 GiB. For a larger disk, set `size="64GiB"` or `size="auto"` on its `<disk>` element in the extracted XML before booting. Connect both drives and boot the PC from the Reflash stick. [Reflash disk sizing](https://github.com/TechSologic/reflash#grow-an-appliance-disk-automatically)

## Verify a download

**For the current build**, save the download and its matching `.sha256` file together. On Linux or WSL, run `sha256sum --check` in that directory with the checksum filename. For example, verify the OVA with this command.

```sh
sha256sum --check unolock-flatcar-amd64.ova.sha256
```

Confirm that the exact filename reports `OK` before using it. This checks the file for corruption.

**For a release marked as signed**, get `SHA256SUMS`, `SHA256SUMS.minisig` and the download from the same tag. Place VM images beside the manifest and USB downloads in a `reflash/` subfolder. Obtain the trusted `unolock-release.pub` through the UnoLock install guide and save it beside the manifest. From that directory, run both checks and confirm that Minisign verifies the signature and your chosen download reports `OK`. [UnoLock install guide](https://docs.unolock.com/self-hosted/install.html#virtualbox-appliance)

```sh
minisign -Vm SHA256SUMS -p unolock-release.pub &&
  sha256sum --check --ignore-missing SHA256SUMS
```

For a signed Reflash ISO, the release also includes its detached `.iso.asc` signature. The Reflash OpenPGP primary key fingerprint is `EFDA 60AD BAFB 1249 52D4 523A 2832 B3F4 5429 3693`. [Verify the Reflash ISO](https://github.com/TechSologic/reflash#download-and-verify-the-signed-iso)

## Versions and links

The build directory and GitHub release tag use `MAJOR.MINOR.PATCH.YYYYMMDD`. After the first public signed release, use these URLs in the website and project guides. Replace `TAG` with the build name and `FILENAME` with the exact asset name from that release.

| Link purpose | URL pattern |
| --- | --- |
| Latest stable release | `https://github.com/TechSologic/unolock-downloads/releases/latest` |
| A file from the latest stable release | `https://github.com/TechSologic/unolock-downloads/releases/latest/download/FILENAME` |
| A file from a specific build | `https://github.com/TechSologic/unolock-downloads/releases/download/TAG/FILENAME` |

Maintainers can build and sign all five downloads with one script. Attach the verified files to a draft release with the corresponding source, notices and software bill of materials where applicable. Each release asset must be under 2 GiB. [Build and signing instructions](BUILDING.md) · [GitHub release asset limits](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas)

## License

Repository-authored documentation is licensed under [GNU AGPL v3.0 only](LICENSE). Release assets and bundled components carry their own license terms and notices.
