# Build the UnoLock downloads

Run `./build-release.sh` in this repository. It writes one complete set to `builds/node/TAG/` and refuses to overwrite an existing version. It does not upload anything.

## Inputs

Use an amd64 Linux build host with Python 3, GNU coreutils, QEMU, Docker with Buildx, Butane, ignition-validate, Cosign, GnuPG and the pristine `OVMF_VARS_4M.fd` from the OVMF package. The default firmware path is `/usr/share/OVMF/OVMF_VARS_4M.fd`. Set `OVMF_VARS` if your package installs it elsewhere. [Node build prerequisites](https://github.com/TechSologic/unolock-federated-node/tree/main/packaging/flatcar#build-ova-and-vmdk)

Keep the node and Reflash Security Host checkouts beside this repository. The default directory names are `unolock-federated-node-public` and `reflash`. Set `NODE_SOURCE` or `REFLASH_SOURCE` to use different paths. [Reflash source repository](https://github.com/TechSologic/reflash)

By default the script builds `reflash-amd64.hybrid.iso` on a dedicated Debian 13 amd64 build host running as root. To reuse a tested ISO, set `REFLASH_BUILD_DIR` to its original build directory containing the ISO, `packages.txt`, `build.txt`, `SHA256SUMS` and any detached signatures. Use a Reflash ISO whose verified `build.txt` lists QCOW2 and automatic guest RAM support. Existing automation can still use `LAUNCHER_SOURCE` and `LAUNCHER_BUILD_DIR`. [Reflash build prerequisites](https://github.com/TechSologic/reflash#build-from-source)

## Run the build

Use the UnoLock node version and the build date for `tag`, for example `2.0.30.20261206`. Use the same name for the build directory, offline signing and GitHub release tag. Supply the exact Flatcar version, digest-pinned node image, trusted node image public key and Sigstore bundle for that digest. The optional final two arguments are a digest-pinned recovery worker and its Sigstore bundle, following the node builder’s first-boot provisioning procedure.

```sh
tag="${node_version}.$(date +%Y%m%d)"
./build-release.sh "$tag" "$flatcar_version" "$node_image" \
  "$image_public_key" "$node_sigstore_bundle"
```

The OVA, standalone VMDK and QCOW2 go in the version directory. The command converts the VMDK to QCOW2 and compares the disks sector by sector. The `reflash/` subfolder holds the Reflash ISO, the appliance-drive ZIP, their per-file checksums and the Reflash build records. The ZIP contains the same standalone QCOW2 as the VM download, the appliance definition `portable-appliance-launcher.xml` and a fresh copy of the UEFI variables template. The packaged definition requests automatic RAM with a 4096 MiB minimum.

## Signing and checksums

- For a signed set, supply `MINISIGN_SECRET_KEY` and `MINISIGN_PUBLIC_KEY` as file paths and install Minisign. The script signs the release manifest, then verifies the signature against the supplied public key. Keep the customer's trusted copy of the public key in the UnoLock install guide.
- The script verifies existing Reflash signatures against the public key in the Reflash source repository. It packages the upstream manifest as `reflash/reflash-SHA256SUMS` alongside its `.asc` signature when available. For an unsigned ISO it uses the project's OpenPGP key if available in the signing keyring. Set `SIGNING_KEY` to select the project's signing subkey explicitly.
- Every build gets a verified `SHA256SUMS` covering the output files, plus a `.sha256` for each of the five downloads. With no release key configured, the build records **SHA-256 only**. A requested or existing signature that fails verification stops the build.

To keep the Minisign key offline, build with the key variables unset. Transfer the complete version directory to the signing machine and take the manifest digest from the build log through a trusted channel. With both key paths set on the signing machine, run the same script there. It verifies the recorded digest and every file before adding the detached signature.

```sh
./build-release.sh --sign "builds/node/$tag" "$manifest_sha256"
```

Use `BUILD_ROOT` to change the output parent. After testing the version on its target platforms, attach the files from the version directory and `reflash/` individually to the matching GitHub draft release, using their existing filenames. The signed manifest records paths relative to the version directory.
