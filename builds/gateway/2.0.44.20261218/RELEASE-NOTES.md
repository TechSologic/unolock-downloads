# UnoLock downloads 2.0.44.20261218

## UnoLock Gateway 2.0.44-dev.20261218

This unsigned development build uses Flatcar 4757.2.5 (amd64). Use a fresh VM for testing. The OVA, VMDK and QCOW2 contain the same preloaded gateway. Use EFI with 4 GiB of RAM. The private console prompts for setup on first boot.

- Source revision `4be234ea37718d058186e279361ce4c5ef1a8611`
- Gateway image `unolock-gateway:dev-20261218-4be234ea`
- Local OCI digest `sha256:f5b648701d92be59dec22c5c14806f22e75b19a81b38655a18f33667422aee7d`
- Linux amd64 sha256:a4533946ab9b7c54a1198ee106a8e5ce0306461a543097e267da8d26413209e5
- Ignition SHA256 907cdec8b00989ddf2ba38970b67f6ff6aba8178a25415762f54b02258518e0c

The three disks compared equal. The OVA passed a VirtualBox import dry run. A disposable QCOW2 overlay reached the gateway setup prompt under UEFI with external networking blocked. This check did not exercise public routing, DNS, TLS issuance or live forwarding.
