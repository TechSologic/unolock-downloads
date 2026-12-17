#!/usr/bin/env bash
# Integration check for release assembly with tiny builder outputs and disposable signing keys.
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
reflash_source=${REFLASH_SOURCE:-${LAUNCHER_SOURCE:-$repo/../reflash}}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export NODE_SOURCE=$work/node REFLASH_SOURCE=$work/reflash BUILD_ROOT=$work/builds/node
export GNUPGHOME=$work/gnupg OVMF_VARS=$work/OVMF_VARS_4M.fd
unset REFLASH_BUILD_DIR LAUNCHER_BUILD_DIR LAUNCHER_SOURCE SIGNING_KEY MINISIGN_SECRET_KEY MINISIGN_PUBLIC_KEY
mkdir -p -- "$NODE_SOURCE/packaging/flatcar" "$REFLASH_SOURCE/keys" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
ln -s "$reflash_source/examples" "$REFLASH_SOURCE/examples"
ln -s "$reflash_source/scripts" "$REFLASH_SOURCE/scripts"
truncate -s 540672 "$OVMF_VARS"
iso=reflash-amd64.hybrid.iso
cat > "$REFLASH_SOURCE/build.sh" <<'BUILDER'
#!/bin/bash
set -eu
[[ $1 == --output ]]
mkdir "$2"
cd "$2"
iso=reflash-amd64.hybrid.iso
echo 'sample ISO bytes' > "$iso"
printf '%s\n' 'fixture source' 'Appliance disk formats: qcow2 vmdk' 'Appliance memory sizing: fixed auto' > build.txt
echo 'fixture package list' > packages.txt
sha256sum "$iso" packages.txt build.txt > SHA256SUMS
BUILDER
cat > "$NODE_SOURCE/packaging/flatcar/build-appliance" <<'BUILDER'
#!/bin/bash
set -eu
mkdir "$5"
cd "$5"
disk=unolock-flatcar-amd64
printf 'fixture OVA bytes' > "$disk.ova"
truncate -s 4M ../fixture.raw
printf 'guest sector data' | dd of=../fixture.raw conv=notrunc status=none
"${QEMU_IMG:-qemu-img}" convert -f raw -O vmdk ../fixture.raw "$disk.vmdk"
sha256sum "$disk.ova" "$disk.vmdk" > SHA256SUMS
BUILDER
chmod +x "$REFLASH_SOURCE/build.sh" "$NODE_SOURCE/packaging/flatcar/build-appliance"
git -C "$NODE_SOURCE" init -q
git -C "$NODE_SOURCE" add .
git -C "$NODE_SOURCE" -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -qm fixture
build() { "$repo/build-release.sh" "$1" 1.2.3 fixture public-key bundle; }
reject() {
    if build "$1" >"$work/rejected.log" 2>&1; then echo "Unexpected success for $1" >&2; exit 1; fi
    grep -Fq -- "$2" "$work/rejected.log" || { cat "$work/rejected.log"; exit 1; }
}

reject v1.0.0-dev.1 'Invalid release name'
reject 1.0.0.20260229 'Invalid release name'
build 1.0.0.20260301
first=$BUILD_ROOT/1.0.0.20260301
[[ ! -e $first/SHA256SUMS.minisig && ! -e $first/reflash/$iso.asc ]]
[[ ! -e $first/portable && ! -e $first/$iso && ! -e $first/unolock-flatcar-appliance-usb.zip ]]
(cd "$first" && sha256sum --strict --check SHA256SUMS && sha256sum --check -- *.sha256)
(cd "$first/reflash" && sha256sum --check -- *.sha256 && sha256sum --strict --check reflash-SHA256SUMS)
python3 - "$first" <<'PY'
from pathlib import Path
import sys
from xml.etree import ElementTree as ET
from zipfile import ZipFile

directory = Path(sys.argv[1])
disk = "unolock-flatcar-amd64.qcow2"
with ZipFile(directory / "reflash" / "unolock-flatcar-appliance-usb.zip") as archive:
    assert set(archive.namelist()) == {disk, "firmware-vars.fd", "portable-appliance-launcher.xml"}
    assert archive.read(disk) == (directory / disk).read_bytes()
    domain = ET.fromstring(archive.read("portable-appliance-launcher.xml"))
    assert domain.find("memory").attrib == {"unit": "MiB", "size": "auto"}
    assert domain.findtext("memory") == "4096"
    assert domain.find("devices/disk/source").get("file") == disk
    assert domain.find("devices/disk/driver").get("type") == "qcow2"
    assert domain.find("os/nvram").text == "firmware-vars.fd"
PY
reject 1.0.0.20260301 'Build already exists'

export SIGNING_KEY=fixture@example.invalid
gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "$SIGNING_KEY" ed25519 sign 1d
gpg --armor --export "$SIGNING_KEY" > "$REFLASH_SOURCE/keys/release-key.asc"
export MINISIGN_SECRET_KEY=$work/secret.key MINISIGN_PUBLIC_KEY=$work/release.pub
minisign -GW -p "$MINISIGN_PUBLIC_KEY" -s "$MINISIGN_SECRET_KEY" >/dev/null
read -r first_digest _ < <(sha256sum "$first/SHA256SUMS")
touch "$first/reflash/extra-file"
if "$repo/build-release.sh" --sign "$first" "$first_digest"; then exit 1; fi
rm -- "$first/reflash/extra-file"
mv -- "$first/reflash" "$work/moved-reflash"
ln -s "$work/moved-reflash" "$first/reflash"
if "$repo/build-release.sh" --sign "$first" "$first_digest"; then exit 1; fi
rm -- "$first/reflash"
mv -- "$work/moved-reflash" "$first/reflash"
if "$repo/build-release.sh" --sign "$first" wrong-digest; then exit 1; fi
[[ ! -e $first/SHA256SUMS.minisig ]]
mv -- "$first" "$BUILD_ROOT/1.0.0.20260305"
if "$repo/build-release.sh" --sign "$BUILD_ROOT/1.0.0.20260305" "$first_digest"; then exit 1; fi
mv -- "$BUILD_ROOT/1.0.0.20260305" "$first"
"$repo/build-release.sh" --sign "$first" "$first_digest"
minisign -Vm "$first/SHA256SUMS" -p "$MINISIGN_PUBLIC_KEY"
build 1.0.0.20260302
signed=$BUILD_ROOT/1.0.0.20260302
minisign -Vm "$signed/SHA256SUMS" -p "$MINISIGN_PUBLIC_KEY"
(cd "$signed" && sha256sum --strict --check SHA256SUMS)
minisign -GW -p "$work/wrong.pub" -s "$work/other.key" >/dev/null
MINISIGN_PUBLIC_KEY=$work/wrong.pub reject 1.0.0.20260304 'Signature key id'
[[ ! -e $BUILD_ROOT/1.0.0.20260304 ]]

# Reusing a signed Reflash ISO must retain its signatures and reject tampering.
export REFLASH_BUILD_DIR=$work/prebuilt
mkdir "$REFLASH_BUILD_DIR"
cp -- "$signed/reflash"/{"$iso","$iso.asc",packages.txt,build.txt} "$REFLASH_BUILD_DIR/"
cp "$signed/reflash/reflash-SHA256SUMS" "$REFLASH_BUILD_DIR/SHA256SUMS"
cp "$signed/reflash/reflash-SHA256SUMS.asc" "$REFLASH_BUILD_DIR/SHA256SUMS.asc"
unset SIGNING_KEY MINISIGN_SECRET_KEY MINISIGN_PUBLIC_KEY
build 1.0.0.20260303
cmp "$signed/reflash/$iso.asc" "$BUILD_ROOT/1.0.0.20260303/reflash/$iso.asc"
printf 'tampered' >> "$REFLASH_BUILD_DIR/$iso"
(cd "$REFLASH_BUILD_DIR" && sha256sum "$iso" packages.txt build.txt > SHA256SUMS)
reject 1.0.0.20260304 'BAD signature'
[[ ! -e $BUILD_ROOT/1.0.0.20260304 ]]

# Older host releases use their original basename in both signed manifests.
legacy=portable-appliance-launcher-amd64.hybrid.iso
export LAUNCHER_SOURCE=$REFLASH_SOURCE LAUNCHER_BUILD_DIR=$work/legacy
unset REFLASH_SOURCE REFLASH_BUILD_DIR
mkdir "$LAUNCHER_BUILD_DIR"
cp "$first/reflash/$iso" "$LAUNCHER_BUILD_DIR/$legacy"
cp "$first/reflash/"{packages.txt,build.txt} "$LAUNCHER_BUILD_DIR/"
(cd "$LAUNCHER_BUILD_DIR" && sha256sum "$legacy" packages.txt build.txt > SHA256SUMS)
SIGNING_KEY=fixture@example.invalid build 1.0.0.20260306
legacy_release=$BUILD_ROOT/1.0.0.20260306/reflash
(cd "$legacy_release" && sha256sum --strict --check reflash-SHA256SUMS && gpg --verify "$legacy.asc" "$legacy")
echo 'Appliance disk formats: qcow2 vmdk' > "$LAUNCHER_BUILD_DIR/build.txt"
(cd "$LAUNCHER_BUILD_DIR" && sha256sum "$legacy" packages.txt build.txt > SHA256SUMS)
reject 1.0.0.20260307 'must support automatic guest RAM'
echo 'host before QCOW2 support' > "$LAUNCHER_BUILD_DIR/build.txt"
(cd "$LAUNCHER_BUILD_DIR" && sha256sum "$legacy" packages.txt build.txt > SHA256SUMS)
reject 1.0.0.20260307 'must support standalone QCOW2'
echo 'Release assembly, checksum fallback, signing, reuse and tamper checks passed.'
