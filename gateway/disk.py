#!/usr/bin/env python3
"""Prepare a pristine gateway disk and export the same sectors in all formats."""
import hashlib
from pathlib import Path
import runpy
import subprocess
import sys
import tarfile
from types import SimpleNamespace
from uuid import uuid4
from xml.dom import minidom

STEM = "unolock-gateway-flatcar-amd64"
OVF = "http://schemas.dmtf.org/ovf/envelope/1"
VBOX = "http://www.virtualbox.org/ovf/machine"
RASD = "http://schemas.dmtf.org/wbem/wscim/1/cim-schema/2/CIM_ResourceAllocationSettingData"


def digest(file):
    h = hashlib.sha256()
    with file.open("rb") as f:
        for block in iter(lambda: f.read(1048576), b""):
            h.update(block)
    return h.hexdigest()


def img(*args):
    subprocess.run(["qemu-img", *args], check=True)


def preseed(node, profile, upstream, vmdk, work):
    builder = runpy.run_path(str(node / "packaging/flatcar/build-ova"))
    work.mkdir()
    args = SimpleNamespace(qemu_image=upstream, vbox_disk=vmdk)
    # In offline mode Ignition carries the entire gateway archive. The node
    # builder's registry, node and transfer worker are deliberately unused.
    builder["prepare_disk"](args, work, None, profile, work / "blobs", "")


def ova(template, disk, target):
    xml = minidom.parse(str(template))
    file, = xml.getElementsByTagNameNS(OVF, "File")
    file.setAttributeNS(OVF, "ovf:href", disk.name)
    file.setAttributeNS(OVF, "ovf:size", str(disk.stat().st_size))
    volume, = xml.getElementsByTagNameNS(OVF, "Disk")
    volume.setAttributeNS(OVF, "ovf:capacity", str(20 * 1024**3))
    if volume.hasAttributeNS(OVF, "capacityAllocationUnits"):
        volume.removeAttributeNS(OVF, "capacityAllocationUnits")
    disk_id = str(uuid4())
    volume.setAttributeNS(VBOX, "vbox:uuid", disk_id)
    system, = xml.getElementsByTagNameNS(OVF, "VirtualSystem")
    system.setAttributeNS(OVF, "ovf:id", "UnoLock-Gateway")
    identifier, = xml.getElementsByTagNameNS("*", "VirtualSystemIdentifier")
    identifier.firstChild.nodeValue = "UnoLock-Gateway"
    machine, = xml.getElementsByTagNameNS(VBOX, "Machine")
    machine.setAttribute("name", "UnoLock-Gateway")
    machine.setAttribute("uuid", "{" + str(uuid4()) + "}")
    for kind, key, value in [
        ("Image", "uuid", "{" + disk_id + "}"), ("CPU", "count", "1"),
        ("Memory", "RAMSize", "4096"), ("NAT", "localhost-reachable", "false"),
        ("Adapter", "MACAddress", "080027" + uuid4().hex[:6].upper()),
    ]:
        element, = machine.getElementsByTagNameNS("*", kind)
        element.setAttribute(key, value)
    for item in xml.getElementsByTagNameNS(OVF, "Item"):
        kind, = item.getElementsByTagNameNS(RASD, "ResourceType")
        values = {"3": ("1", "1 virtual CPU"), "4": ("4096", "4096 MB of memory")}
        if kind.firstChild.nodeValue in values:
            count, description = values[kind.firstChild.nodeValue]
            for tag in ("Caption", "ElementName", "VirtualQuantity"):
                element, = item.getElementsByTagNameNS(RASD, tag)
                element.firstChild.nodeValue = count if tag == "VirtualQuantity" else description
    ovf = disk.with_suffix(".ovf")
    ovf.write_bytes(xml.toxml(encoding="UTF-8"))
    manifest = disk.with_suffix(".mf")
    manifest.write_text("".join(f"SHA256({p.name})= {digest(p)}\n" for p in (ovf, disk)))
    with tarfile.open(target, "x", format=tarfile.USTAR_FORMAT) as out:
        for path in (ovf, manifest, disk):
            entry = out.gettarinfo(path, arcname=path.name)
            entry.uid = entry.gid = entry.mtime = 0
            entry.uname = entry.gname = ""
            entry.mode = 0o644
            with path.open("rb") as f:
                out.addfile(entry, f)


def export(work, template, output):
    output.mkdir()
    qcow = output / (STEM + ".qcow2")
    vmdk = output / (STEM + ".vmdk")
    stream = work / (STEM + "-disk1.vmdk")
    img("convert", "-O", "qcow2", "-c", work / "target.qcow2", qcow)
    img("resize", qcow, "20G")
    img("check", qcow)
    for path, kind in ((vmdk, "monolithicSparse"), (stream, "streamOptimized")):
        img("convert", "-O", "vmdk", "-o", "subformat=" + kind, qcow, path)
        img("compare", qcow, path)
    ova(template, stream, output / (STEM + ".ova"))
    for path in sorted(output.iterdir()):
        if path.stat().st_size >= 2**31:
            raise ValueError("Release file too large")
        path.with_suffix(path.suffix + ".sha256").write_text(digest(path) + "  " + path.name + "\n")


if __name__ == "__main__":
    mode, *args = sys.argv[1:]
    {"preseed": preseed, "export": export}[mode](*(Path(p).resolve() for p in args))
