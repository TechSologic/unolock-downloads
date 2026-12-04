# UnoLock Downloads

This private repository holds versioned UnoLock installation artifacts and the files needed to verify them.

## Internal builds

- [Portable Appliance Launcher disk-growth build](builds/launcher/per-disk-growth-20261202/RELEASE-NOTES.md) is an unsigned development ISO.
- [Flatcar update privacy QA build](builds/flatcar/2.0.20-privacy-qa.20261203/RELEASE-NOTES.md) contains the OVA and VMDK with a checksum manifest signed by a disposable QA key.

Install [Git LFS](https://git-lfs.com/) and run `git lfs pull` from the checkout to download the full images.

| Download | Use |
| --- | --- |
| UnoLock Flatcar OVA | Import a prebuilt UnoLock node into VirtualBox. |
| UnoLock Flatcar VMDK | Attach a standalone boot disk to a compatible EFI VM. |
| Flatcar Ignition installer | Provision a compatible Flatcar host with the release's node image. |
| Portable Appliance Launcher ISO | Create a bootable USB for the portable VM launcher. |

## Verify signed releases

Find signed releases under [GitHub Releases](https://github.com/TechSologic/unolock-downloads/releases).

Download the image, checksum manifest, and signature from the same release. Obtain the release signing key or confirm its fingerprint through the relevant project documentation or a previously trusted copy.

- For the OVA, VMDK, and Ignition installer, verify `SHA256SUMS.minisig` with the trusted UnoLock appliance release key, then verify the SHA-256 entry for the exact file you downloaded. The accompanying Cosign bundle verifies the node container image by digest. [UnoLock install guide](https://docs.unolock.com/self-hosted/install.html)
- For the portable launcher ISO, use GnuPG to verify both `.iso.asc` and `SHA256SUMS.asc` with the trusted launcher key. Its primary fingerprint is `EFDA60ADBAFB124952D4523A2832B3F454293693`. After confirming the fingerprint independently, follow the verification and installation instructions in the bundled source archive's README.

Release notes identify the upstream source revision, supported platforms, and qualification status. Where applicable, the release also includes installation inputs, corresponding source, third-party notices, and a software bill of materials. Use the source revision identified in the release notes for the software deployed by the artifacts.

## License

Repository-authored documentation is licensed under [GNU AGPL v3.0 only](LICENSE). Release assets and bundled components carry their own license terms and notices.
