"""Stage selected UE2 assets so UCC can save them inside the destination .u."""

import argparse
import io
import struct
from pathlib import Path

TEXTURE_PACKAGE = "FixedXWeapons_TEX"
TEXTURES = {
    "SniperTex0", "SniperTex0_EMIT", "SniperShader0", "SniperScreen1",
    "SniperScreen1Pan", "SniperScreen1P", "SniperScreen1C",
    "SniperScreen1Cshader", "SniperScreen2",
}
STANDALONE = 0x00080000


class Package:
    def __init__(self, path):
        self.data = bytearray(path.read_bytes())
        self.stream = io.BytesIO(self.data)
        tag, _, _, count, offset, self.exports, self.export_offset, self.imports, self.import_offset = (
            struct.unpack("<9I", self.stream.read(36))
        )
        if tag != 0x9E2A83C1:
            raise ValueError(f"Unsupported package header in {path}")

        self.names = []
        self.name_entries = []
        self.name_offset = offset
        self.stream.seek(offset)
        for _ in range(count):
            entry_start = self.stream.tell()
            size = self.index()
            encoding = "utf-16-le" if size < 0 else "latin-1"
            length = abs(size) * (2 if size < 0 else 1)
            position = self.stream.tell()
            value = self.stream.read(length).decode(encoding).split("\0", 1)[0]
            self.names.append(value)
            self.name_entries.append((entry_start, position, length, encoding))
            self.stream.read(4)
        self.name_end = self.stream.tell()

    def index(self):
        first = self.stream.read(1)[0]
        value = first & 63
        if first & 64:
            shift = 6
            for _ in range(4):
                part = self.stream.read(1)[0]
                value |= (part & 127) << shift
                if not part & 128:
                    break
                shift += 7
        return -value if first & 128 else value

    def rebind_textures(self, package_name):
        index = self.names.index(TEXTURE_PACKAGE)
        start, offset, length, encoding = self.name_entries[index]
        replacement = (package_name + "\0").encode(encoding)
        if len(replacement) <= length:
            self.data[offset:offset + length] = replacement.ljust(length, b"\0")
            return

        # Move the name table so longer package names cannot shift any
        # serialized export payload or change an object's name index.
        units = len(replacement) // (2 if encoding == "utf-16-le" else 1)
        if units >= 64:
            raise ValueError("Package name is too long for a single-byte compact index")
        size = units | (128 if encoding == "utf-16-le" else 0)
        name_table = (
            self.data[self.name_offset:start] + bytes((size,)) + replacement
            + self.data[offset + length:self.name_end]
        )
        struct.pack_into("<I", self.data, 16, len(self.data))
        self.data.extend(name_table)

    def root_imports(self):
        self.stream.seek(self.import_offset)
        roots = set()
        for _ in range(self.imports):
            self.index()
            self.index()
            outer = struct.unpack("<i", self.stream.read(4))[0]
            name = self.names[self.index()]
            if outer == 0:
                roots.add(name)
        return roots

    def export_entries(self):
        self.stream.seek(self.export_offset)
        for _ in range(self.exports):
            self.index()
            self.index()
            self.stream.read(4)
            name = self.names[self.index()]
            offset = self.stream.tell()
            flags = struct.unpack("<I", self.stream.read(4))[0]
            if self.index():
                self.index()
            yield name, offset, flags

    def retain(self, names):
        found = set()
        for name, offset, flags in self.export_entries():
            if name in names:
                found.add(name)
            else:
                # UCC saves referenced dependencies as well as standalone roots.
                struct.pack_into("<I", self.data, offset, flags & ~STANDALONE)
        if found != names:
            raise ValueError(f"Missing expected source assets: {sorted(names - found)}")


def source(root, relative):
    installed = root / relative
    if installed.is_file():
        return installed
    for pack in root.glob("Fixed UT2004 Weapons-*/XELUS - Fixed UT2004 Weapons v1.0"):
        candidate = pack / relative
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(relative)


def inputs(root, name):
    staged = root / name / "EmbeddedXelus"
    return staged, (
        root / "Textures" / f"{name}.utx",
        staged / "LightningMesh.ukx",
        staged / "LightningPickup.usx",
    )


def lightning_meshes(name):
    meshes = {"LightningRifle_3rd"}
    if name == "UTCompv51":
        meshes.add("LightningRifle_1st")
    return meshes


def stage(root, name):
    directory, outputs = inputs(root, name)
    if any(path.exists() for path in outputs):
        raise FileExistsError("A staging output already exists")
    definitions = (
        ("Textures/FixedXWeapons_TEX.utx", TEXTURES, False),
        ("Animations/FixedXWeapons_MESH.ukx", lightning_meshes(name), True),
        ("StaticMeshes/FixedXweapons_SM.usx", {"LightningRiflePickup"}, True),
    )
    resources = []
    for relative, names, rebind in definitions:
        resource = Package(source(root, relative))
        if rebind:
            resource.rebind_textures(name)
        resource.retain(names)
        resources.append(resource)

    directory.mkdir(exist_ok=True)
    written = []
    try:
        for output, resource in zip(outputs, resources):
            with output.open("xb") as stream:
                written.append(output)
                stream.write(resource.data)
    except OSError:
        for output in written:
            output.unlink(missing_ok=True)
        raise


def clean(root, name):
    directory, outputs = inputs(root, name)
    for output in outputs:
        output.unlink(missing_ok=True)
    if directory.is_dir() and not any(directory.iterdir()):
        directory.rmdir()


def verify(root, name):
    package = Package(root / "System" / f"{name}.u")
    external = {item for item in package.root_imports() if item.casefold().startswith("fixedx")}
    if external:
        raise ValueError(f"XELUS packages are still imported: {sorted(external)}")
    exported = {entry[0] for entry in package.export_entries()}
    needed = TEXTURES | lightning_meshes(name) | {"LightningRiflePickup"}
    if not needed.issubset(exported):
        raise ValueError(f"Missing embedded assets: {sorted(needed - exported)}")
    if name == "ThirdPersonShooter" and "LightningRifle_1st" in exported:
        raise ValueError("Unexpected first-person mesh in ThirdPersonShooter")
    if "LightningAmmoPickup" in exported:
        raise ValueError("Unexpected ammo asset in the build")
    print(f"{name}.u: selected XELUS assets embedded; no FixedX imports.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("stage", "clean", "verify"))
    parser.add_argument("root", type=Path)
    parser.add_argument("package", choices=("ThirdPersonShooter", "UTCompv51"))
    args = parser.parse_args()
    {"stage": stage, "clean": clean, "verify": verify}[args.action](args.root.resolve(), args.package)
