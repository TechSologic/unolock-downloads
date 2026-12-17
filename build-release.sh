#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

usage() {
    cat <<'EOF'
Usage: ./build-release.sh TAG FLATCAR_VERSION NODE_IMAGE IMAGE_PUBLIC_KEY IMAGE_BUNDLE [WORKER_IMAGE WORKER_BUNDLE]
       ./build-release.sh --sign builds/node/TAG MANIFEST_SHA256

Use NODE_VERSION.YYYYMMDD (for example, 2.0.30.20261206) and digest-pinned image references.
Builds OVA, VMDK and QCOW2 in builds/node/TAG/ and both USB downloads in builds/node/TAG/reflash/.
NODE_SOURCE and REFLASH_SOURCE override the sibling source checkout paths.
REFLASH_BUILD_DIR reuses a local Reflash build with its original SHA256SUMS.
OVMF_VARS selects a pristine OVMF_VARS_4M.fd. BUILD_ROOT overrides builds/node/.
Set MINISIGN_SECRET_KEY and MINISIGN_PUBLIC_KEY to sign the complete manifest.
SIGNING_KEY selects the Reflash OpenPGP key. Existing Reflash signatures are verified.
EOF
}
fail() { echo "$*" >&2; exit 1; }
validate_tag() {
    local tag=$1 build_date=${1##*.}
    if [[ ! $tag =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]{8}$ ]] ||
       [[ $(date -u -d "$build_date" +%Y%m%d 2>/dev/null) != "$build_date" ]]; then
        fail "Invalid release name '$tag'. Use NODE_VERSION.YYYYMMDD with a valid build date."
    fi
}
require_keys() {
    [[ -s ${MINISIGN_SECRET_KEY:-} && -s ${MINISIGN_PUBLIC_KEY:-} ]] || fail 'Supply both Minisign keys.'
    command -v minisign >/dev/null || fail 'Missing minisign'
}
sign_manifest() {
    local manifest=$1 signature=$2 tag=$3
    minisign -Sm "$manifest" -s "$MINISIGN_SECRET_KEY" -x "$signature" -t "UnoLock downloads $tag"
    minisign -Vm "$manifest" -p "$MINISIGN_PUBLIC_KEY" -x "$signature"
}
release_checksums() (
    cd -- "$1"
    shopt -s dotglob nullglob
    files=()
    for entry in *; do
        case "$entry" in
            SHA256SUMS|SHA256SUMS.minisig) continue ;;
            # Offline signing also accepts manifests from before the directory rename.
            reflash|portable)
                [[ -d $entry && ! -L $entry ]] || fail "Unexpected release entry: $entry"
                files+=("$entry"/*)
                ;;
            *) files+=("$entry") ;;
        esac
    done
    for file in "${files[@]}"; do
        [[ -f $file && ! -L $file ]] || fail "Unexpected release entry: $file"
        sha256sum -- "$file"
    done
)
if [[ ${1:-} == --help ]]; then usage; exit 0; fi
if [[ ${1:-} == --sign ]]; then
    [[ $# == 3 ]] || { usage >&2; exit 2; }
    release=$(realpath -e -- "$2")
    tag=$(basename -- "$release")
    validate_tag "$tag"
    require_keys
    manifest=$release/SHA256SUMS
    [[ -f $manifest && ! -L $manifest ]] || fail "Missing release manifest in $release"
    scratch=$(mktemp -d -- "$(dirname -- "$release")/.signing.XXXXXXXX")
    trap 'rm -rf -- "$scratch"' EXIT
    cp -- "$manifest" "$scratch/SHA256SUMS"
    read -r digest _ < <(sha256sum -- "$scratch/SHA256SUMS")
    [[ $digest == "$3" ]] || fail 'SHA256SUMS differs from the recorded build digest.'
    # Compare all files in the transferred directory with the original manifest.
    release_checksums "$release" | sort > "$scratch/actual"
    sort -- "$scratch/SHA256SUMS" | cmp - "$scratch/actual"
    IFS= read -r heading < "$release/RELEASE-NOTES.md"
    [[ $heading == "# UnoLock downloads $tag" ]] || fail 'Directory name differs from the release notes.'
    if [[ -e $manifest.minisig ]]; then
        minisign -Vm "$scratch/SHA256SUMS" -p "$MINISIGN_PUBLIC_KEY" -x "$manifest.minisig"
    else
        sign_manifest "$scratch/SHA256SUMS" "$scratch/signature" "$tag"
        if [[ -e $release/unolock-release.pub ]]; then
            minisign -Vm "$scratch/SHA256SUMS" -p "$release/unolock-release.pub" -x "$scratch/signature"
        fi
        cmp -- "$scratch/SHA256SUMS" "$manifest"
        ln -- "$scratch/signature" "$manifest.minisig"
    fi
    echo "Verified signed release manifest: $manifest"
    exit 0
fi
if [[ $# != 5 && $# != 7 ]]; then usage >&2; exit 2; fi
tag=$1
validate_tag "$tag"
repo=$(cd -- "$(dirname -- "$0")" && pwd -P)
node=$(realpath -e -- "${NODE_SOURCE:-$repo/../unolock-federated-node-public}")
launcher=$(realpath -e -- "${REFLASH_SOURCE:-${LAUNCHER_SOURCE:-$repo/../reflash}}")
firmware=$(realpath -e -- "${OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}")
[[ -f $firmware && -s $firmware ]] || fail 'A pristine OVMF variable-store template is required.'
out=$(realpath -m -- "${BUILD_ROOT:-$repo/builds/node}")
dest=$out/$tag
[[ ! -e $dest && ! -L $dest ]] || fail "Build already exists: $dest"
qemu_img=${QEMU_IMG:-qemu-img}
command -v "$qemu_img" >/dev/null || fail "Missing $qemu_img"
if [[ -n ${MINISIGN_SECRET_KEY:-} || -n ${MINISIGN_PUBLIC_KEY:-} ]]; then
    require_keys
fi

mkdir -p -- "$out"
work=$(mktemp -d -- "$out/.build-$tag.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
assets=$work/assets
reflash_dir=$assets/reflash
disk=unolock-flatcar-amd64
usb=unolock-flatcar-appliance-usb.zip

prebuilt=${REFLASH_BUILD_DIR:-${LAUNCHER_BUILD_DIR:-}}
if [[ -n $prebuilt ]]; then
    launcher_dir=$(realpath -e -- "$prebuilt")
else
    launcher_dir=$work/launcher
    env -u SIGNING_KEY "$launcher/build.sh" --output "$launcher_dir"
fi

iso=reflash-amd64.hybrid.iso
if [[ ! -e $launcher_dir/$iso && -f $launcher_dir/portable-appliance-launcher-amd64.hybrid.iso ]]; then
    iso='portable-appliance-launcher-amd64.hybrid.iso'
fi

# Snapshot only upstream release files. Verify the copied bytes before signing.
snapshot=$work/launcher-input
mkdir -- "$snapshot"
cp --reflink=auto -- "$launcher_dir/$iso" "$snapshot/"
cp -- "$launcher_dir"/{SHA256SUMS,packages.txt,build.txt} "$snapshot/"
(cd "$snapshot" && sha256sum -- "$iso" packages.txt build.txt | cmp - SHA256SUMS)
grep -Eq '^Appliance disk formats: (.* )?qcow2( |$)' "$snapshot/build.txt" ||
    fail 'The Reflash boot ISO must support standalone QCOW2 disks. Build or supply a QCOW2-capable host.'
grep -Eq '^Appliance memory sizing: (.* )?auto( |$)' "$snapshot/build.txt" ||
    fail 'The Reflash boot ISO must support automatic guest RAM sizing.'
launcher_signature='SHA-256 only'
launcher_key=$launcher/keys/release-key.asc
if [[ -e $launcher_dir/$iso.asc || -e $launcher_dir/SHA256SUMS.asc ]]; then
    cp -- "$launcher_dir/$iso.asc" "$launcher_dir/SHA256SUMS.asc" "$snapshot/"
elif [[ -n ${SIGNING_KEY:-} ]] || gpg --batch --list-secret-keys EFDA60ADBAFB124952D4523A2832B3F454293693 >/dev/null 2>&1; then
    "$launcher/scripts/sign-release.sh" "$snapshot" "$work/signed-launcher"
    snapshot=$work/signed-launcher
fi
if [[ -e $snapshot/$iso.asc ]]; then
    mkdir -m 700 -- "$work/gnupg"
    gpg --homedir "$work/gnupg" --batch --dearmor --output "$work/launcher.gpg" "$launcher_key"
    for name in "$iso" SHA256SUMS; do
        gpgv --homedir "$work/gnupg" --keyring "$work/launcher.gpg" "$snapshot/$name.asc" "$snapshot/$name"
    done
    launcher_signature='OpenPGP verified'
fi

"$node/packaging/flatcar/build-appliance" "$2" "$3" "$4" "$5" "$assets" "${@:6}"
(cd "$assets" && sha256sum --strict --check SHA256SUMS)
mv -- "$assets/SHA256SUMS" "$work/appliance-SHA256SUMS"
"$qemu_img" convert -f vmdk -O qcow2 "$assets/$disk.vmdk" "$assets/$disk.qcow2"
"$qemu_img" check -f qcow2 "$assets/$disk.qcow2"
"$qemu_img" compare -f vmdk -F qcow2 "$assets/$disk.vmdk" "$assets/$disk.qcow2"

mkdir -- "$reflash_dir"
python3 - "$assets/$disk.qcow2" "$firmware" "$launcher/examples/portable-appliance-launcher.xml" "$reflash_dir/$usb" <<'PY'
from pathlib import Path
import sys
import uuid
from xml.etree import ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED

disk, firmware, example, archive = map(Path, sys.argv[1:])
domain = ET.parse(example).getroot()
identity = uuid.uuid4()
domain.find("name").text = "unolock-flatcar"
domain.find("uuid").text = str(identity)
domain.find("vcpu").text = "1"
memory = domain.find("memory")
memory.set("unit", "MiB")
memory.set("size", "auto")
memory.text = "4096"
os_node = domain.find("os")
os_node.set("firmware", "efi")
os_node.find("type").set("machine", "pc-q35-10.0")
ET.SubElement(os_node, "nvram").text = "firmware-vars.fd"
domain.find("devices/disk/driver").set("type", "qcow2")
domain.find("devices/disk/source").set("file", disk.name)
domain.find("devices/interface/mac").set("address", "52:54:00:" + identity.bytes[-3:].hex(":"))
with ZipFile(archive, "x", compression=ZIP_DEFLATED, compresslevel=1) as output:
    output.writestr("portable-appliance-launcher.xml", ET.tostring(domain, encoding="utf-8"))
    output.write(firmware, "firmware-vars.fd")
    output.write(disk, disk.name)
with ZipFile(archive) as result:
    bad_member = result.testzip()
    if bad_member:
        raise ValueError(f"ZIP integrity check failed for {bad_member}")
PY

mv -- "$snapshot/$iso" "$snapshot/build.txt" "$snapshot/packages.txt" "$reflash_dir/"
if [[ -e $snapshot/$iso.asc ]]; then
    mv -- "$snapshot/$iso.asc" "$reflash_dir/"
    mv -- "$snapshot/SHA256SUMS.asc" "$reflash_dir/reflash-SHA256SUMS.asc"
    cp -- "$launcher_key" "$reflash_dir/release-key.asc"
fi
mv -- "$snapshot/SHA256SUMS" "$reflash_dir/reflash-SHA256SUMS"
manifest_status='SHA-256 only'
if [[ -n ${MINISIGN_SECRET_KEY:-} ]]; then
    manifest_status='Minisign signed'
    cp -- "$MINISIGN_PUBLIC_KEY" "$assets/unolock-release.pub"
fi
source_git=(git -c "safe.directory=$node" -C "$node")
revision=$("${source_git[@]}" rev-parse HEAD)
if [[ -n $("${source_git[@]}" status --porcelain) ]]; then revision+=" (working tree modified)"; fi
{
    echo "# UnoLock downloads $tag"
    echo
    echo "Flatcar $2 for amd64"
    echo "Node image: $3"
    echo "Appliance builder revision: $revision"
    echo "Reflash Security Host build details: reflash/build.txt"
    echo "Manifest at build time: $manifest_status"
    echo "Reflash ISO detached signature at build time: $launcher_signature"
} > "$assets/RELEASE-NOTES.md"

(
    cd "$assets"
    release_checksums "$assets" > "$work/SHA256SUMS"
    for artifact in "$disk.ova" "$disk.vmdk" "$disk.qcow2" "reflash/$iso" "reflash/$usb"; do
        awk -v file="$artifact" -v name="${artifact##*/}" '$2 == file {print $1 "  " name}' "$work/SHA256SUMS" > "$artifact.sha256"
        test -s "$artifact.sha256"
    done
    sha256sum -- *.sha256 reflash/*.sha256 >> "$work/SHA256SUMS"
    mv -- "$work/SHA256SUMS" .
    sha256sum --strict --check SHA256SUMS
)
if [[ -n ${MINISIGN_SECRET_KEY:-} ]]; then
    sign_manifest "$assets/SHA256SUMS" "$assets/SHA256SUMS.minisig" "$tag"
fi
chmod +rx "$assets" "$reflash_dir"
chmod +r "$assets"/* "$reflash_dir"/*
mv -T --no-clobber -- "$assets" "$dest"
[[ ! -d $assets ]] || fail "Build already exists: $dest"
printf 'Build ready: %s\nRelease manifest: %s\nReflash ISO: %s\n' "$dest" "$manifest_status" "$launcher_signature"
sha256sum -- "$dest/SHA256SUMS"
find "$dest" -type f -size +2147483647c \
    -printf 'Exceeds the GitHub Release limit of less than 2 GiB per file: %P (%s bytes)\n' >&2
