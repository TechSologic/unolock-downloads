# UnoLock Backup Target local build dev-20261218-4be234ea

This unsigned development build uses Flatcar 4757.2.5 (amd64). Use a fresh VM and test data. The OVA, VMDK and QCOW2 contain the same preloaded backup target. Use EFI with 4 GiB of RAM. Keep the pairing screen private.

- Source revision `4be234ea37718d058186e279361ce4c5ef1a8611`
- Backup target image `unolock-backup-target:dev-20261218-4be234ea`
- Local OCI digest `sha256:8c6a9987f5a7f26c130c15b5daa3fa6ac3c45f2b92be9689fe4446677aff2346`
- Transfer worker tested with this target `sha256:6fbc0fce3f3ae1ce9fd3dbfcf24505cae50fcad784b7ecc467be4247968f9669`

The three disks compared equal. The OVA passed a VirtualBox import dry run. A disposable QCOW2 overlay displayed a readable pairing QR under UEFI with external networking blocked. The Docker tests covered backup and restore through a local SOCKS fixture with synthetic data.

## Reflash USB setup

Use the same Reflash boot ISO as the federated node with the dedicated **backup target** ZIP. The ISO starts the host. The second drive stores the backup target and its data. This local development pair is unsigned.

1. Verify the [boot ISO](reflash/reflash-amd64.hybrid.iso) and [backup target ZIP](reflash/unolock-backup-target-appliance-usb.zip) against their adjacent SHA-256 files.
2. Disconnect the appliance drive. Write the ISO to a spare USB stick in DD mode. This erases the selected stick.
3. Extract all three files from the ZIP to the root of a separate writable ext4 or NTFS drive. Keep the original filenames. The QCOW2 starts with a virtual capacity of 20 GiB. Allow room for it to grow. FAT32 limits individual files to less than 4 GiB.
4. Connect both drives to an x86-64 PC with virtualization enabled. Boot from the Reflash USB stick. The guest uses automatic RAM sizing with a 4 GiB minimum. Allow additional memory for the host.
5. Keep the pairing QR private. Shut down the guest before disconnecting the appliance drive and wait for Reflash to confirm safe removal.

The ZIP contains the same QCOW2 as the standalone download, a backup target launcher definition and fresh UEFI variables. The [Reflash build record](reflash/build.txt) identifies the host version.
