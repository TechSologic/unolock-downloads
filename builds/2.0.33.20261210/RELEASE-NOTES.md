# UnoLock downloads 2.0.33.20261210

Flatcar 4757.2.4 for amd64
Node image: techsologic/unolock-federated-node@sha256:10822f610435a1d840198e6e08a998aa19b6abceeadd82c815ad1f32e4fe338e
Appliance builder revision: 90e2919d943441a23b4872002c0f0921146c14ea
Reflash Security Host build details: reflash/build.txt
Manifest at build time: SHA-256 only
Reflash ISO detached signature at build time: SHA-256 only

## Qualification

- Both Docker Hub `2.0.33` tags were read back and verified with the pinned UnoLock Cosign key. The node passed the proxy smoke test against its published digest.
- The Flatcar inputs passed OpenPGP verification. The appliance builder preloaded the node and worker into the OVA and prepared the standalone VMDK for digest-pinned provisioning. The OVA internal manifest and VirtualBox import dry run passed. The QCOW2 integrity check and sector comparison against the VMDK passed.
- The Reflash ISO was rebuilt from the committed source recorded in `reflash/build.txt`. Its cold-boot and hot-plug tests passed for both USB SSD and USB flash drive fixtures. The appliance ZIP passed its CRC check and includes the standalone QCOW2, the portable appliance definition and fresh UEFI firmware variables.
- The matching ISO and ZIP selected 6496 MiB in the 8 GiB test VM and booted Flatcar Linux 6.12.118 with software emulation for the inner guest. The nested KVM run on this host paused before guest boot and reported no block-device errors.
