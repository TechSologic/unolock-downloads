# UnoLock downloads 2.0.30.20261206

Flatcar 4757.2.4 for amd64
Node image: techsologic/unolock-federated-node@sha256:d6d60df11b10a5ac7df57a4d5dbbdd0f05b4e0570f093c95d7c6f1c2f5b1618e
Appliance builder revision: f9d44ee3d810af3a27ff63d12796f23b6bf324d1 (working tree modified)
Reflash Security Host build `reflash-auto-ram-20261206`. [Boot ISO](reflash/reflash-amd64.hybrid.iso) · [Build details](reflash/build.txt) · [Upstream checksums](reflash/reflash-SHA256SUMS)
Release manifest: SHA-256 only
Reflash ISO: SHA-256 only

The appliance ZIP contains the standalone 20 GiB QCOW2, its UEFI variables and its XML definition. Existing VMDK drives still boot. To grow the QCOW2, set `size="auto"` or a fixed minimum such as `size="64GiB"` on the disk in the XML before starting the guest. [Disk sizing](https://github.com/TechSologic/reflash#grow-an-appliance-disk-automatically)

The appliance now chooses its RAM at each boot, from 4 GiB to 32 GiB, leaving at least 1 GiB of available memory for Reflash and QEMU. Remove the `size="auto"` attribute from the memory element to request a fixed size. Use the ISO and ZIP from this build together. [Guest RAM settings](https://github.com/TechSologic/reflash#size-guest-ram-automatically)
