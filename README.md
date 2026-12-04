# UnoLock Downloads

This private repository holds versioned UnoLock installation artifacts and the files needed to verify them. Find the downloads under [GitHub Releases](https://github.com/TechSologic/unolock-downloads/releases).

| Download | Use |
| --- | --- |
| UnoLock Flatcar OVA | Import a prebuilt UnoLock node into VirtualBox. |
| UnoLock Flatcar VMDK | Attach a standalone boot disk to a compatible EFI VM. |
| Flatcar Ignition installer | Provision a compatible Flatcar host with the release's node image. |
| Portable Appliance Launcher ISO | Create a bootable USB for the portable VM launcher. |

## Verify before installing

Download the image, checksum manifest, and signature from the same release. Obtain the release signing key or confirm its fingerprint through the relevant project documentation or a previously trusted copy.

- For the OVA, VMDK, and Ignition installer, verify `SHA256SUMS.minisig` with the trusted UnoLock appliance release key, then verify the SHA-256 entry for the exact file you downloaded. The accompanying Cosign bundle verifies the node container image by digest. [UnoLock install guide](https://docs.unolock.com/self-hosted/install.html)
- For the portable launcher ISO, verify the detached `.iso.asc` signature against the trusted launcher OpenPGP key. Use the signed `SHA256SUMS` to verify the build information and package list. [Launcher verification guide](https://github.com/TechSologic/portable-appliance-launcher#download-and-verify-the-signed-iso)

Release notes identify the upstream source revision, supported platforms, and qualification status. Where applicable, the release also includes installation inputs, corresponding source, third-party notices, and a software bill of materials. Use the source revision identified in the release notes for the software deployed by the artifacts.

## License

Repository-authored documentation is licensed under [GNU AGPL v3.0 only](LICENSE). Release assets and bundled components carry their own license terms and notices.
