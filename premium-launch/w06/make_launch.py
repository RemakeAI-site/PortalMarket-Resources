"""Build a content-addressed Web delta from a Godot 4.7.2 pack.

Usage: python make_launch.py final.pck baseline/web delta [--html shell.html]
       [--proof /path/outside-web] [--universal]
Copy the resulting delta over the baseline web files. Never remove the original
wasm or pm-world-* chunks: they are referenced byte-for-byte, not duplicated.
"""
from pathlib import Path
import argparse
import gzip
import hashlib
import json
import re
import struct

HERE = Path(__file__).resolve().parent
HEAD = 112
LOADER = "portal-loading-store-d142d718047a3df2.js"
ENGINE = "index-engine-pc-3a4f5f9a6c4b8780.js"
FOREST = ("Bark_NormalTree.png", "Bark_NormalTree_Normal.png",
          "Leaves_NormalTree_C.png", "CommonTree_1.gltf")


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_dir(raw):
    if struct.unpack_from("<8I", raw) != (0x43504447, 4, 4, 7, 2, 2, HEAD, 0):
        raise ValueError("Expected unencrypted Godot 4.7.2 resource pack")
    offset, = struct.unpack_from("<Q", raw, 32)
    count, = struct.unpack_from("<I", raw, offset)
    entries = {}
    i = offset + 4
    for _ in range(count):
        size, = struct.unpack_from("<I", raw, i)
        k = raw[i+4:i+4+size].rstrip(b"\x00").decode("utf-8")
        i += size + 4
        start, length, md5, flags = struct.unpack_from("<QQ16sI", raw, i)
        i += 36
        value = raw[HEAD+start:HEAD+start+length]
        if (flags or not k or k in entries or len(value) != length
                or hashlib.md5(value).digest() != md5):
            raise ValueError(f"Bad entry: {k!r}")
        entries[k] = (start, length, md5, flags)
    return entries


def pad(buf, multiple=16):
    buf.extend(b"\x00" * (-len(buf) % multiple))


def append_segment(buf, entries, files):
    for k, value in sorted(files.items()):
        if k in entries:
            raise ValueError(f"Duplicate entry: {k}")
        pad(buf)
        entries[k] = (len(buf)-HEAD, len(value), hashlib.md5(value).digest(), 0)
        buf.extend(value)
    pad(buf)


def append_dir(buf, entries):
    pad(buf)
    offset = len(buf)
    struct.pack_into("<Q", buf, 32, offset)
    buf.extend(struct.pack("<I", len(entries)))
    for k, desc in sorted(entries.items()):
        key = bytearray(k, "utf-8")
        pad(key, 4)
        buf.extend(struct.pack("<I", len(key)) + key + struct.pack("<QQ16sI", *desc))
    pad(buf)
    if read_dir(bytes(buf)) != entries:
        raise ValueError("Generated directory mismatch")
    return offset


def variant_payloads(files, variant):
    """Keep actual original texture bytes. Only rewrite dual .import descriptors
    for targets whose WebGL2 compressed format support has been established.
    The 'both' pack retains the original renderer-selected dual remaps unchanged.
    """
    parts = {k: {} for k in ("app", "common", "s3tc", "etc2")}
    for k, value in files.items():
        if k.endswith((".s3tc.ctex", ".etc2.ctex")):
            kind = k.split(".")[-2]
            if variant in ("both", kind):
                parts[kind][k] = value
        elif k.endswith(".import") and b"path.s3tc=" in value and b"path.etc2=" in value:
            if variant != "both":
                paths = dict(re.findall(rb'^path\.(s3tc|etc2)="res://([^"]+)"$', value, re.M))
                if set(paths) != {b"etc2", b"s3tc"} or paths[variant.encode()].decode() not in files:
                    raise ValueError(f"Invalid dual remap {k}")
                value = re.sub(rb"^path\.(s3tc|etc2)=[^\n]*\n",
                               lambda m: m[0].replace(b"path."+m[1], b"path", 1)
                               if m[1] == variant.encode() else b"", value, flags=re.M)
            parts["app"][k] = value
        elif k.startswith((".godot/imported/", "assets/", "portal_surfaces/", "licenses/")):
            parts["common"][k] = value
        else:
            parts["app"][k] = value
    return parts


def patch_engine(src):
    """Tiny browser wrapper changes only. Do not edit the compiled Godot module."""
    def edit(old, new):
        nonlocal src
        if src.count(old) != 1:
            raise ValueError(f"Expected exactly one engine marker: {old}")
        src = src.replace(old, new, 1)
    edit("return !!document.createElement('canvas').getContext(['webgl', 'webgl2'][majorVersion - 1]);", """
            const gl = document.createElement('canvas').getContext(['webgl', 'webgl2'][majorVersion - 1]);
            if (gl && majorVersion === 2) portalLoading.selectGraphics(gl);
            return !!gl;""".strip())
    # No Response.arrayBuffer() holding a second entire PCK. Retry only failed
    # transfer chunks, not all the successful chunks behind a failed PCK stream.
    before = "return retry(loadFetch.bind(null, file, loadingFiles, fileSize, raw), DOWNLOAD_ATTEMPTS_MAX);"
    edit(before, """if (file === 'index.pck' && !raw) {
            const item = loadingFiles[file] = { total: portalLoading.packSize, loaded: 0, done: false };
            return portalLoading.loadPack().then(function (bytes) {
                item.loaded = bytes.byteLength;
                return bytes;
            }).finally(function () { item.done = true; });
        }
        if (file === 'index.wasm') return loadFetch(file, loadingFiles, fileSize, raw);
        """ + before)
    return src


def build(args):
    web, out, proof = args.web, args.output, args.proof
    out.mkdir(parents=True, exist_ok=True)
    if proof:
        proof.mkdir(parents=True, exist_ok=True)
    raw = args.pack.read_bytes()
    source = (web / LOADER).read_text()
    original = json.loads(re.search(r"const portalAssets = (.+);", source)[1])
    assets = {k: v for k, v in original.items() if k.startswith("pm-world-") or k == "index.wasm"}
    base_bytes = sum(length for k, (parts, *_) in original.items() if not k.startswith("pm-world-")
                     for name, length, sha in parts)
    summary = {"packs": {}, "baseBytes": base_bytes, "universal": args.universal}
    def unpack(k):
        compressed = bytearray()
        for name, n, sha in assets[k][0]:
            data = (web / name).read_bytes()
            if len(data) != n or digest(data) != sha:
                raise ValueError(f"Invalid baseline chunk: {name}")
            compressed.extend(data)
        body = gzip.decompress(compressed)
        if len(body) != assets[k][1]:
            raise ValueError(f"Incomplete source: {k}")
        return body
    def write_named(prefix, content, extension):
        name = f"{prefix}-{digest(content)[:16]}.{extension}"
        (out / name).write_bytes(content)
        return name
    emitted = {}
    def emit(key, data):
        if key in emitted:
            if emitted[key] != digest(data):
                raise ValueError("Conflicting segment " + key)
            return key
        emitted[key] = digest(data)
        packed = gzip.compress(data, compresslevel=9, mtime=0)
        parts = []
        for i in range(0, len(packed), 7*1024*1024):
            chunk = packed[i:i+7*1024*1024]
            name = write_named("pm-" + key, chunk, "bin")
            parts.append([name, len(chunk), digest(chunk)])
        assets[key] = [parts, len(data), "application/octet-stream"]
        return key

    # Store city replaced shop.street(). The only remaining live users of these
    # four resources are expedition.gd and lumoria_atlas.gd in world 1.
    forest, core = {}, {}
    for key, (off, length, _, _) in read_dir(raw).items():
        value = raw[HEAD+off:HEAD+off+length]
        is_tree = (key.startswith("assets/forest/") and key.rsplit("/", 1)[1] in
                   [x+".import" for x in FOREST]) or (
                   key.startswith(".godot/imported/") and
                   key.rsplit("/", 1)[1].startswith(tuple(x+"-" for x in FOREST)))
        (forest if is_tree else core)[key] = value
    if len(forest) != 8:
        raise ValueError("Recheck Lumoria links: expected four imported models/textures and remaps")
    if re.search(rb"(?m)^[ \t]+(?:self\.)?street\(", core["scripts/shop.gd"]):
        raise ValueError("The shop uses legacy street(); forest cannot be deferred")
    # Keep every existing world-1 gzip transfer intact. A supplement contains
    # only the transferred resources and replacement directory. The sole change
    # within the original world bytes is the little-endian directory pointer.
    base = unpack("pm-world-1.pck")
    entries, full = read_dir(base), bytearray(base)
    append_segment(full, entries, forest)
    position = append_dir(full, entries)
    if full[:32] != base[:32] or full[40:len(base)] != base[40:] or position >= 2**32:
        raise ValueError("Invalid World 1 extension")
    summary["forest"] = {"file": emit("world-1-forest", bytes(full[len(base):])), "directory": position}
    for key in list(assets):
        if key.startswith("pm-world-") and proof:
            (proof/key).write_bytes(full if key == "pm-world-1.pck" else unpack(key))
    unpack("index.wasm")
    for variant in (("both",) if args.universal else ("both", "s3tc", "etc2")):
        data, entries = bytearray(raw[:HEAD]), {}
        sections = []
        for name, items in variant_payloads(core, variant).items():
            if not items:
                continue
            start = 0 if name == "app" else len(data)
            append_segment(data, entries, items)
            sections.append((variant+"-app" if name == "app" else name, start, len(data)))
        pos = append_dir(data, entries)
        sections.append((variant+"-index", pos, len(data)))
        ids = [emit(key, bytes(data[start:end])) for key, start, end in sections]
        plan = {"files": ids, "size": len(data)}
        summary["packs"][variant] = plan
        if proof:
            (proof / (variant+".pck")).write_bytes(data)
        cost = sum(n for k in ["index.wasm", *ids] for _, n, _ in assets[k][0])
        print(variant, "pack", len(data), "cold bytes", cost, "delta", cost-base_bytes,
              f"{100*(1-cost/base_bytes):.1f}% less")
    def js(value):
        return json.dumps(value, separators=(",", ":"), ensure_ascii=False)
    loader = ('"use strict";\nconst portalAssets = ' + js(assets) + ';\n' +
              'const portalPacks = ' + js(summary["packs"]) + ';\n' +
              'const portalForest = ' + js(summary["forest"]) + ';\n' +
              (HERE/"launch_loader.js").read_text())
    loader_name = write_named("portal-loading-launch", loader.encode(), "js")
    engine_name = write_named("index-engine-launch", patch_engine((web / ENGINE).read_text()).encode(), "js")
    html = (args.html or web/"index.html").read_text()
    if LOADER not in html or ENGINE not in html:
        raise ValueError("Missing source loader or engine in HTML")
    html = html.replace(LOADER, loader_name).replace(ENGINE, engine_name)
    html = re.sub(r'("index\.pck"\s*:\s*)\d+', lambda m:m[1]+str(summary["packs"]["both"]["size"]), html)
    (out/"index.html").write_text(html)
    summary.update(loader=loader_name, engine=engine_name)
    if proof:
        (proof/"manifest.json").write_text(json.dumps(summary, indent=2))
    print("Scripts:", loader_name, engine_name)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("pack", type=Path)
    cli.add_argument("web", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--proof", type=Path, help="Local-only native verification packs")
    cli.add_argument("--html", type=Path, help="Shell retaining the source loader/engine names")
    cli.add_argument("--universal", action="store_true", help="Export both compressed GPU formats together")
    build(cli.parse_args())
