#!/usr/bin/env python3
"""Turn a digest-pinned UnoLock Gateway export into a validated Flatcar profile."""
import hashlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile

HERE = Path(__file__).resolve().parent


def check(condition, message):
    if not condition:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def pack(tar, name, data):
    item = tarfile.TarInfo(name)
    item.size = len(data)
    tar.addfile(item, io.BytesIO(data))


def prepare(ref, raw, archive, output):
    check(re.fullmatch(r"techsologic/unolock-gateway@sha256:[0-9a-f]{64}", ref), "Expected a pinned gateway")
    check(sha(raw) == ref.split(':')[-1], "Wrong registry digest")
    platform, = [item for item in json.loads(raw)["manifests"]
                 if item["platform"]["os"] == "linux" and item["platform"]["architecture"] == "amd64"]
    output.mkdir()
    tag = "localhost/unolock-gateway:" + platform["digest"].split(':')[-1]
    # Export only the selected manifest and its verified blobs. Name it locally
    # for both the Docker archive and OCI readers. No first-boot pull is needed.
    with tarfile.open(archive) as source, tarfile.open(output / "gateway.tar", "w") as dest:
        def copy_blob(item):
            digest = item["digest"]
            check(re.fullmatch(r"sha256:[a-f0-9]{64}", digest), "Invalid digest")
            name = "blobs/sha256/" + digest[7:]
            data = source.extractfile(name).read()
            check(len(data) == item["size"] and sha(data) == digest[7:], "Invalid blob " + name)
            pack(dest, name, data)
            return name, data

        manifest = json.loads(copy_blob(platform)[1])
        config_path, config_data = copy_blob(manifest["config"])
        config = json.loads(config_data)
        check(config["architecture"] == "amd64" and config["os"] == "linux", "Wrong platform")
        check(config["config"]["Entrypoint"] == ["/usr/local/bin/unolock-gateway"], "Wrong program")
        layers = [copy_blob(layer)[0] for layer in manifest["layers"]]
        pack(dest, "manifest.json", json.dumps([{"Config": config_path, "RepoTags": [tag], "Layers": layers}]).encode())
        platform["annotations"] = {"io.containerd.image.name": tag, "org.opencontainers.image.ref.name": tag}
        pack(dest, "index.json", json.dumps({"schemaVersion": 2, "manifests": [platform]}).encode())
        pack(dest, "oci-layout", b'{"imageLayoutVersion":"1.0.0"}')
    (output / "image").write_text(tag + "\n")
    (output / "SHA256SUMS").write_text(sha((output / "gateway.tar").read_bytes()) + "  gateway.tar\n")
    shutil.copyfile(HERE / "gateway-host", output / "gateway-host")
    profile = output / "config.ign"
    with profile.open("wb") as f:
        subprocess.run(["butane", "--strict", "--files-dir", output, HERE / "gateway.bu"], stdout=f, check=True)
    subprocess.run(["ignition-validate", profile], check=True)
    print("Linux amd64", platform["digest"])
    print("Source revision", config["config"]["Labels"]["org.opencontainers.image.revision"])
    print("Ignition SHA256", sha(profile.read_bytes()))


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit("Usage: prepare.py IMAGE@sha256:DIGEST RAW_REGISTRY_INDEX DOCKER_SAVE_TAR NEW_DIRECTORY")
    prepare(sys.argv[1], Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]), Path(sys.argv[4]))
