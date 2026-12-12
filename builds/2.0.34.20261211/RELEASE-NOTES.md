# UnoLock downloads 2.0.34.20261211

Flatcar 4757.2.4 for amd64
Node image: techsologic/unolock-federated-node@sha256:78790389d12e4b83f9e19427ccb4c9e654fb2b7e571e421c48059544b1a6183c
Appliance builder revision: f5ec3a0678101e5a1ee0ac5827a7cb464bfa59a3
Reflash Security Host build details: reflash/build.txt
Manifest at build time: SHA-256 only
Reflash ISO detached signature at build time: SHA-256 only

## Qualification

- The node and transfer worker 2.0.34 image tags passed registry and offline Cosign signature verification. The published node passed the proxy check and the published worker passed its OAuth configuration check. The worker image is `docker.io/techsologic/unolock-transfer@sha256:7bb593eccf771123d69ecadd198500e8522a3e1509410477384b500ddfd9e83f`.
- Flatcar inputs passed OpenPGP verification. The OVA internal manifest and VirtualBox import dry run passed. The QCOW2 passed its integrity check and matched the standalone VMDK sector for sector. The appliance ZIP passed its CRC check and contains the verified QCOW2.
- The Reflash host ISO passed cold-boot and hot-plug discovery with both USB SSD and flash drive fixtures. The matched ISO and appliance ZIP selected 6518 MiB in an 8 GiB VM. The inner guest booted Linux 6.12.118 under software emulation. The nested KVM guest failed the boot check on this workstation.
