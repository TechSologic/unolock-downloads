# UnoLock downloads 2.0.32.20261210

Flatcar 4757.2.4 for amd64
Node image: techsologic/unolock-federated-node@sha256:306ef5d61e57e94cddf9e88300b5cb60bb58a777f1fd426de1d2735136448134
Appliance builder revision: de297c1eceba4ec7c619770c08c0780dca4871d8
Reflash Security Host build details: reflash/build.txt
Manifest at build time: SHA-256 only
Reflash ISO detached signature at build time: SHA-256 only

## Qualification

- The node `2.0.32` and `stable` tags resolve to the node digest above. Signed appliance policy v2, sequence 1, binds that digest, the worker digest in `build-inputs.txt`, and host bundle `sha256:03c5cdf4ff27474627141e8b3e6e6817359101e5f7fd4962e946e82f715fde04`. The policy expires 2027-01-09 05:11:48 UTC. The `latest` tag remains on the previous release.
- Flatcar 4757.2.4 images and OVF passed OpenPGP verification. The builder reached `UNOLOCK_APPLIANCE_DISK_READY` for both the preloaded OVA and the empty-cache VMDK. The final manifest, OVA internal manifest, ZIP CRC, QCOW2 integrity, and VMDK/QCOW2 data comparison passed.
- A fresh VirtualBox 7.2.22 import of the exact OVA reached the first-admin QR on the default console. It returned to that screen after a restart with its network cable disconnected. A fresh EFI QEMU/KVM VM booted from a writable overlay of the exact VMDK, started both node and transfer services, and reached the first-admin QR.

This internal build has SHA-256 checksums, but no Minisign manifest signature or Reflash OpenPGP signature. A populated-node upgrade, Safe access, and backup workflow were not exercised. No public downloads release was published.
