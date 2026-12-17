# UnoLock downloads 2.0.39.20261216

## UnoLock Gateway for Flatcar

Use one disk for one gateway VM. The gateway forwards TLS to the federated node. Keep the VM console, snapshots and disks private. Anyone controlling the console can configure forwarding and display the node connection secret.

- Import the OVA into VirtualBox, or attach the QCOW2 or standalone VMDK as an EFI boot disk with a supported disk controller, DHCP networking, 4 GiB RAM and one or more virtual CPUs. The virtual capacity is 20 GiB.
- Use a public network or arrange forwarding to the VM for TCP 443 and 2333. The OVA starts with NAT. Configure a public address or inbound forwarding before testing external access.
- Give the tunnel endpoint and the public node separate DNS names pointing to the gateway. Boot and type `setup` at the private graphical or serial console. Enter the gateway name first and the node name second. Each new installation creates its own credentials.
- Type `show`, enter the node hostname and follow the private console prompt. Save only the displayed JSON object in an owner-only `node.json` file. Transfer it privately to Node Admin under **Set up gateway HTTPS**. Keep credentials out of terminal recordings. Clearing the screen cannot erase recordings.
- To serve another node, type `add`. This restarts forwarding, switches to multi-node routing and keeps existing connection credentials. Use `show` for the new hostname.
- SSH is disabled. Protect configured VM backups. Use a fresh download for a separate gateway instead of cloning a configured disk.

See [the gateway operations guide](https://github.com/TechSologic/unolock-federated-node/blob/main/docs/operations/gateway.md) for DNS, certificate issuance, tunnel configuration and operational limits.

## Verify the download

Use Cosign 3.1.4 and independently verify the UnoLock release public key against the trusted node release channel. The SHA-256 fingerprint of the DER public key is `6ce6b32bb670a157060c1f737f3241378b38ec11d77c3f407df315f6b64b2298`. A key shipped alongside a download alone cannot establish its authenticity.

Each disk and the checksum manifest use a detached Cosign blob bundle. These signatures use the pinned key without a public transparency log or timestamp service. The following example verifies the OVA. Substitute the QCOW2 or VMDK filename for other formats.

```bash
set -euo pipefail
file=unolock-gateway-flatcar-amd64.ova
test "$(openssl pkey -pubin -in node-image.pub -outform DER | sha256sum | cut -d" " -f1)" = 6ce6b32bb670a157060c1f737f3241378b38ec11d77c3f407df315f6b64b2298
cosign verify-blob --key node-image.pub --insecure-ignore-tlog --bundle SHA256SUMS.sigstore.json SHA256SUMS
cosign verify-blob --key node-image.pub --insecure-ignore-tlog --bundle "$file.sigstore.json" "$file"
sha256sum --check --ignore-missing SHA256SUMS
```

## Build inputs

- Flatcar Stable 4757.2.5 for Linux amd64. Upstream image and OVF signatures checked against Flatcar primary fingerprint `F88CFEDEFF29A5B4D9523864E25D9AED0593B34A`.
- Embedded gateway `techsologic/unolock-gateway@sha256:186763853db92055426412a0975c707c287beef4348933bae3c252254d4125bf`.
- Linux amd64 manifest `sha256:1ba365acf694bfe37469f13fca2a208d8262f77e8fc2413291ef049e011811d8`.
- Gateway source revision `baf0de91ec80bf56b3f5e97b1cde581a27ec875c`.
- Ignition SHA-256 `a0dedb784e97cef9ed37bf6127fd0d7bb3362eb327a430b75bd8258061a8cfd7`.

## Local qualification

The QCOW2 consistency check, sector comparison of both VMDKs, internal OVA manifest and VirtualBox import dry run passed. QEMU/KVM booted each disk under UEFI on a disposable overlay. Each fresh install generated a distinct gateway public key and passed a local HTTPS request through a real rathole tunnel to a test TLS endpoint. QCOW2 also preserved both routes and credentials across a restart in multi-node mode. This did not test a public VPS, public DNS, certificate issuance or a live VirtualBox or VMware boot.
