# UnoLock downloads 2.0.44.20261218

## UnoLock Federated Node 2.0.44-dev.20261218

Use this local development build with test data only. The node and transfer worker were signed with a disposable development key. The production release key was not used. The development key does not authenticate official updates. The downloads and Reflash boot ISO have SHA-256 checksums only.

## Start a test VM

Import the OVA or use the VMDK or QCOW2 as the boot disk in a new EFI VM with 4 GiB of RAM. Each disk is 20 GiB virtual and already includes both images. Keep the setup console private. The separate node.ign and node-setup.html are build inputs for developers. A fresh installation using those files alone would require unpublished image digests. Use the preloaded disks for this build.

For the two-drive USB setup, use the Reflash ISO from this directory and extract the appliance ZIP to a separate drive. The ZIP contains the same QCOW2, the portable XML with a 4 GiB minimum and automatic RAM sizing, and a fresh UEFI variable store. The Reflash host supports FAT32 media. A FAT32 file must stay under 4 GiB as the VM grows.

## Build inputs

- Flatcar Stable 4757.2.5 for amd64
- Node repository revision `4be234ea37718d058186e279361ce4c5ef1a8611` with package version `2.0.44-dev.20261218` in the build copy
- Node image `sha256:7e2487f9f41ffb782c9b9dd5f27b37ee98962623a366438c6f2a1192bfd633b5`
- Transfer worker `sha256:6fbc0fce3f3ae1ce9fd3dbfcf24505cae50fcad784b7ecc467be4247968f9669`
- Reflash revision `7bf4397c3ae6e84a690b28e14a0fcdfc58697670`

## Checks

Each disk compared equal to the other two. The OVA passed a VirtualBox import dry run. The QCOW2 reached the first administrator setup QR under UEFI on a disposable overlay with external networking blocked. The ZIP and the Reflash checksums passed. Physical USB boot, a live VirtualBox import and production upgrades were outside these checks.
