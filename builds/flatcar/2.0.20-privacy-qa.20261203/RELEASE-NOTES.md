# UnoLock Flatcar update privacy QA build

Built on December 3, 2026 for amd64. The fresh OVA and VMDK contain UnoLock
2.0.20 on Flatcar Stable 4757.2.4 and are intended for isolated QA.

A disposable QA key signs the bundled checksum manifest. The node container
and image signature also belong to the QA environment. The attached
`QA-results.txt` records the virtual-machine tests and qualification limits.

SHA-256 verification covers the OVA, VMDK, matching Ignition installer files,
image signature bundle, and qualification results. Verify the manifest with
`QA-release.pub` for this draft.
