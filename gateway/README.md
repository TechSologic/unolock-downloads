# UnoLock Gateway appliances

Use these scripts from the downloads repository to build the standalone HTTPS gateway. The node and recovery worker have their own appliance. This profile embeds the pinned gateway, creates credentials only during setup, and provides private graphical and serial consoles. The guest uses DHCP, with SSH disabled.

## Prepare the gateway

Use an empty, private working directory on an amd64 Linux machine with Python 3, Docker Buildx, GnuPG, Butane, ignition-validate, QEMU, bzip2 and Cosign 3.1.4. Set `downloads` to this repository's absolute path, `node` to the sibling federated node source and `inputs` to the Flatcar download directory. These commands target Gateway 2.0.39 with Flatcar Stable 4757.2.5.

Use the [Flatcar public key](https://www.flatcar.org/security/image-signing-key/Flatcar_Image_Signing_Key.asc) and download the following files and their matching `.sig` files from [Flatcar Stable amd64](https://stable.release.flatcar-linux.net/amd64-usr/4757.2.5/).

- `version.txt`
- `flatcar_production_virtualbox.ovf`
- `flatcar_production_virtualbox_image.vmdk.bz2`
- `flatcar_production_qemu_image.img.bz2`

```bash
set -euo pipefail
umask 077
src="$downloads/gateway"
bash "$src/verify-flatcar" "$inputs"
bzip2 -dc "$inputs/flatcar_production_virtualbox_image.vmdk.bz2" > upstream.vmdk
bzip2 -dc "$inputs/flatcar_production_qemu_image.img.bz2" > upstream.img

image=techsologic/unolock-gateway@sha256:186763853db92055426412a0975c707c287beef4348933bae3c252254d4125bf
docker pull --platform linux/amd64 "$image"
docker buildx imagetools inspect --raw "$image" > registry.json
docker image save --platform linux/amd64 --output gateway.tar "$image"
python3 "$src/prepare.py" "$image" registry.json gateway.tar profile
python3 "$src/disk.py" preseed "$node" profile/config.ign upstream.img upstream.vmdk vm
tag="2.0.39.$(date -u +%Y%m%d)"
python3 "$src/disk.py" export vm "$inputs/flatcar_production_virtualbox.ovf" "$tag"
```

The registry index digest comes from the gateway release record. The profile builder checks the amd64 manifest, configuration and layer digests against it. The guest loads this local archive each boot. Update the version, pin and Flatcar verification inputs together for a different release.

## Verify and sign

The exporter checks the QCOW2 and compares the virtual sectors of both VMDKs against it. Extract the OVA into an empty directory and verify its internal `.mf` using `sha256sum --check`. Boot disposable overlays of each disk, test the console, check HTTPS forwarding through each tunnel, then restart and check persistence. Keep provisioned disks and test secrets out of the download set.

Put the setup instructions, image reference, source revision, tested platforms and limitations in `$tag/RELEASE-NOTES.md`. Place an independently verified copy of the UnoLock release public key at `$tag/node-image.pub`. For this gateway build the release key is the pinned Cosign key previously used for the node and appliance updates. This is a separate signing workflow from the node download builder's Minisign option.

```bash
(
  cd "$tag"
  sha256sum --check --strict *.sha256
  sha256sum RELEASE-NOTES.md node-image.pub *.ova *.qcow2 *.vmdk *.sha256 > SHA256SUMS
  sha256sum --check --strict SHA256SUMS
)
sha256sum "$tag/SHA256SUMS"
```

Review the complete manifest and record its hash through a trusted channel. Sign only after validating the images. On the signing host use the recorded manifest hash, keeping the encrypted key outside the build tree. The script uses the existing local release key by default. Set `UNOLOCK_IMAGE_SIGNING_KEY` to override its path.

```bash
bash "$src/sign-release" "$tag" "$verified_manifest_sha256"
```

The signer asks once for the encrypted key passphrase in a private terminal. It checks the key fingerprint and file hashes and produces four detached `.sigstore.json` bundles without an external log or timestamp. It verifies the bundles and checksums before copying them to the output. Keep the set in `builds/gateway/TAG/`. The release notes include verification commands for operators.
