# UnoLock downloads 2.0.41.20261216

This internal build runs UnoLock Federated Node 2.0.41 and its matching recovery worker on Flatcar Stable 4757.2.5 for x86-64. All VM disks have a virtual capacity of 20 GiB.

The OVA includes both container images. The standalone VMDK, QCOW2 and Reflash appliance download them from Docker Hub on first boot. For USB installation, use the [Reflash ISO](reflash/reflash-amd64.hybrid.iso) and [appliance ZIP](reflash/unolock-flatcar-appliance-usb.zip) from this build.

## Build inputs

| Component | Verified reference |
| --- | --- |
| Node | `techsologic/unolock-federated-node@sha256:0ec4e8162a1d5e46abd82efba5a77e4db26e9a36433487321181cd13db6e386b` |
| Recovery worker | `docker.io/techsologic/unolock-transfer@sha256:f294625491edee0d41745d5f5c920614d36ca875a9e58f63c48c85b0eb06d4ae` |
| Appliance builder revision | `14e85638949fbf117a9cc4ceee0c4c6835754c7a` |
| Reflash Security Host | [Existing ISO build](reflash/build.txt) from `026f66526d542c370627e75702364258a27349fb` |

The node and worker passed Cosign verification against the pinned release key without a transparency log check. The [Flatcar inputs](build-inputs.txt) passed OpenPGP verification. The [download manifest](SHA256SUMS) and Reflash ISO are unsigned. Use the SHA-256 checksums to check for corruption.

## Verification

- VirtualBox accepted the OVA in an import dry run. With external networking disabled, the OVA disk booted under QEMU/KVM and displayed a readable first-admin setup QR.
- The OVA and standalone VMDK contained the expected Ignition profiles. The QCOW2 passed its integrity check and matched the standalone VMDK sector for sector.
- The ZIP contained the same QCOW2 as the standalone download and a pristine UEFI variables file. Together they booted directly under QEMU/KVM to the Flatcar console with UnoLock setup instructions.
- Reflash discovered the simulated USB drive and selected 6,519 MiB of guest RAM on an 8 GiB VM. On this WSL host, nested KVM reported hardware error `0x7` at startup for both the appliance and a diskless control VM. With software CPU emulation for the inner guest, the same ISO and ZIP reached the Flatcar 6.12.121 kernel.

These tests did not cover physical USB hardware, first-boot downloads from inside the guest, administrator enrollment or a live VirtualBox boot.
