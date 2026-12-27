#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Read-only verifier for Apple's official InstallAssistant.pkg (macOS Tahoe 26.7.5, build 25G450).

Pure Python standard library. Never writes to the package, never modifies disks, and only touches
the network when --online is explicitly given (downloads the 63 KB integrityDataV1 file to memory).

Default checks (seconds, reads only a few MB + the 63 KB integrity data):
  1. Exact file size (18,389,700,804 bytes).
  2. XAR header + compressed TOC SHA-1 equals Apple's sucatalog Digest (3480290e...).
  3. TOC internal checksum (stored in the heap) and XML well-formedness (XXE/DTD refused).
  4. Apple's InstallAssistant.pkg.integrityDataV1 (CNKL) structure, pinned Apple SHA-256 self-identity,
     self-hash trailer, and total length coverage.

What default PASS means (read honestly):
  - Proves it IS Apple's exact official package container (correct TOC digest, correct Apple chunk list,
    exact byte length). It catches wrong packages, wrong versions, truncated downloads and any TOC damage.
  - It does NOT read the 18.4 GB payload, so rare payload-only bit rot is NOT caught without --deep.
  - Pass --deep to stream all 1,754 ten-MiB chunks and verify every chunk's SHA-256 (slow, reads 18.4 GB,
    prints progress and reports exact byte ranges of any damaged chunk so you can re-fetch just that range).

Test/synthetic overrides (--expected-size, --expected-toc-sha1, --allow-custom-integrity)
require an explicit extra flag (--allow-test-overrides) and NEVER print the production PASS wording.
"""
import argparse
import hashlib
import os
import struct
import sys
import urllib.request
import xml.etree.ElementTree as ET
import zlib

XAR_MAGIC = b"xar!"
EXPECTED_SIZE = 18389700804
EXPECTED_TOC_SHA1 = "3480290e79753663ac631c6e654fc27aa43254cd"
EXPECTED_INTEGRITY_SIZE = 63212
EXPECTED_INTEGRITY_SHA256 = "7701c30b9adff0cea04d3e893c967c1f1b2371fca86d5a4015353012eb180340"
INTEGRITY_URL = (
    "https://swcdn.apple.com/content/downloads/56/25/142-76409-A_12GDBACTIY/"
    "h1z8je5npxmtjlll9qr3pnc4gsm5b6dnmf/InstallAssistant.pkg.integrityDataV1"
)
DEFAULT_USB_PKG = "/Volumes/NMINSTALL/InstallAssistant.pkg"
MAX_TOC_COMPRESSED = 64 * (1 << 20)
MAX_TOC_UNCOMPRESSED = 256 * (1 << 20)


class VerifyError(Exception):
    pass


def _alg(name):
    return {
        "sha1": hashlib.sha1,
        "sha256": hashlib.sha256,
        "sha512": hashlib.sha512,
        "md5": hashlib.md5,
    }.get((name or "").lower())


def read_xar_header_and_ctoc(fh):
    fh.seek(0)
    head = fh.read(28)
    if len(head) < 28 or head[:4] != XAR_MAGIC:
        raise VerifyError("not an XAR package (missing 'xar!' header - wrong or incomplete file)")
    size, _ver, clen, ulen, calg = struct.unpack(">HHQQI", head[4:28])
    if size < 28 or size > (1 << 20) or clen == 0 or clen > MAX_TOC_COMPRESSED:
        raise VerifyError("invalid XAR header sizes (file is truncated or not a normal installer package)")
    if ulen > MAX_TOC_UNCOMPRESSED:
        raise VerifyError(f"declared uncompressed TOC length {ulen} exceeds safety limit {MAX_TOC_UNCOMPRESSED}")
    fh.seek(size)
    ctoc = fh.read(clen)
    if len(ctoc) != clen:
        raise VerifyError("compressed TOC is cut short (file truncated)")
    return size, clen, ulen, calg, ctoc


def decompress_toc(ctoc, expected_ulen):
    """Streaming zlib decompress with a HARD uncompressed byte cap (no zip-bomb allocation)."""
    d = zlib.decompressobj(15)
    cap = MAX_TOC_UNCOMPRESSED if not expected_ulen else min(expected_ulen + 1024, MAX_TOC_UNCOMPRESSED)
    out = bytearray()
    view = ctoc
    pos = 0
    while pos < len(view):
        chunk = view[pos:pos + (1 << 20)]
        pos += len(chunk)
        piece = d.decompress(chunk, max(1, cap - len(out) + 1))
        out.extend(piece)
        if len(out) > cap:
            raise VerifyError(f"TOC expands past allowed limit ({cap} bytes) - refusing decompression bomb")
    tail = d.flush(max(1, cap - len(out) + 1))
    out.extend(tail)
    if len(out) > cap:
        raise VerifyError(f"TOC expands past allowed limit ({cap} bytes) during flush")
    if not d.eof:
        raise VerifyError("TOC zlib stream is incomplete (corrupted or truncated)")
    return bytes(out)


def read_toc(fh):
    """Returns (files, heap_offset, toc_checksum_ok). Based on 1401's XAR reader with bounded inflate."""
    size, clen, ulen, _calg, ctoc = read_xar_header_and_ctoc(fh)
    try:
        toc = decompress_toc(ctoc, ulen)
    except VerifyError:
        raise
    except zlib.error as e:
        raise VerifyError(f"the package's table of contents is damaged (zlib error: {e})") from None
    if b"<!DOCTYPE" in toc or b"<!ENTITY" in toc:
        raise VerifyError("TOC contains DOCTYPE/ENTITY declarations - refusing XML entity expansion")
    try:
        root = ET.fromstring(toc)
    except (ET.ParseError, ValueError):
        raise VerifyError("the package's table of contents is damaged (XML parse error)") from None
    if ulen and len(toc) != ulen:
        raise VerifyError(f"TOC uncompressed length mismatch (header {ulen}, got {len(toc)})")

    try:
        heap = size + clen
        ck = root.find("./toc/checksum")
        toc_ok = True
        if ck is not None:
            fn = _alg(ck.get("style", ""))
            off, ln = int(ck.findtext("offset", "0")), int(ck.findtext("size", "0"))
            if off < 0 or ln <= 0 or ln > 128:
                raise VerifyError("invalid TOC checksum offset/size in TOC")
            fh.seek(heap + off)
            stored = fh.read(ln)
            toc_ok = bool(fn) and fn(ctoc).digest() == stored
        files = []

        def walk(node, prefix):
            for f in node.findall("file"):
                name = prefix + (f.findtext("name") or "")
                if (f.findtext("type") or "") == "file":
                    d = f.find("data")
                    if d is not None:
                        ac = d.find("archived-checksum")
                        files.append({
                            "name": name,
                            "offset": int(d.findtext("offset", "0")),
                            "length": int(d.findtext("length", "0")),
                            "size": int(d.findtext("size", "0")),
                            "alg": (ac.get("style") if ac is not None else ""),
                            "digest": ((ac.text or "").strip().lower() if ac is not None else ""),
                        })
                walk(f, name + "/")

        toc_node = root.find("toc")
        walk(toc_node if toc_node is not None else root, "")
    except VerifyError:
        raise
    except (ValueError, TypeError):
        raise VerifyError("TOC contains invalid numeric values for checksum/offset/length") from None

    return files, heap, toc_ok


def toc_digest(path):
    with open(path, "rb") as fh:
        _size, _clen, _ulen, _calg, ctoc = read_xar_header_and_ctoc(fh)
    return hashlib.sha1(ctoc).hexdigest()


def parse_integrity(data):
    """Returns [(offset, size, sha256_bytes), ...] from CNKL integrityDataV1."""
    if len(data) < 36:
        raise VerifyError("integrity data is cut short (< 36 bytes)")
    magic, hsize, ver, cmethod, smethod, count, coff, soff = struct.unpack_from("<4sIBBBxQQQ", data)
    if (magic, hsize, ver, cmethod, smethod, coff) != (b"CNKL", 36, 1, 1, 2, 36) or count <= 0 \
            or soff != coff + 36 * count or len(data) != soff + 32:
        raise VerifyError("integrity data is not in the expected CNKL form")
    if hashlib.sha256(data[:soff]).digest() != data[soff:]:
        raise VerifyError("integrity data fails its own SHA-256 checksum")
    out, off = [], 0
    for i in range(count):
        size, sha = struct.unpack_from("<I32s", data, coff + 36 * i)
        if size == 0:
            raise VerifyError(f"integrity data chunk {i} has zero size")
        out.append((off, size, sha))
        off += size
    return out


def verify_xar_payload(path, progress=None, chunk=4 << 20):
    """--deep-xar check: verifies every file's archived checksum inside the package heap."""
    total = os.path.getsize(path)
    with open(path, "rb") as fh:
        files, heap, toc_ok = read_toc(fh)
        if not toc_ok:
            raise VerifyError("TOC checksum mismatch")
        names = {f["name"] for f in files}
        if "Distribution" not in names and not any(n.endswith("Payload") for n in names):
            raise VerifyError("package has no installer payload")
        done = 0
        for f in sorted(files, key=lambda x: x["offset"]):
            fn = _alg(f["alg"])
            if f["offset"] + f["length"] + heap > total:
                raise VerifyError(f"{f['name']} runs past end of file (truncated)")
            if not fn or not f["digest"]:
                continue
            h = fn()
            fh.seek(heap + f["offset"])
            left = f["length"]
            while left:
                b = fh.read(min(chunk, left))
                if not b:
                    raise VerifyError(f"{f['name']} is cut short")
                h.update(b)
                left -= len(b)
                done += len(b)
                if progress:
                    progress(done, total)
            if h.hexdigest() != f["digest"]:
                raise VerifyError(f"{f['name']} fails its archived checksum - package is damaged")
    return sorted(names)


def find_integrity_file(explicit, script_dir):
    if explicit:
        if not os.path.isfile(explicit):
            raise VerifyError(f"--integrity file not found: {explicit}")
        return explicit
    candidates = [
        os.path.join(script_dir, "InstallAssistant.pkg.integrityDataV1"),
        os.path.join(os.path.dirname(os.path.abspath(script_dir)), "InstallAssistant.pkg.integrityDataV1"),
        "/Volumes/NMINSTALL/InstallAssistant.pkg.integrityDataV1",
    ]
    for c in candidates:
        if os.path.isfile(c):
            return c
    raise VerifyError(
        "InstallAssistant.pkg.integrityDataV1 not found beside the script; keep it next to this script "
        "(it ships in the same folder as Verify-InstallAssistantPkg.py) or pass --integrity <path> / --online"
    )


def load_integrity(explicit, online, script_dir):
    if online:
        print(f"[i] Downloading integrityDataV1 ({EXPECTED_INTEGRITY_SIZE} B) from Apple over HTTPS ...")
        req = urllib.request.Request(INTEGRITY_URL, headers={"User-Agent": "Verify-InstallAssistantPkg/1.0"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            data = resp.read(EXPECTED_INTEGRITY_SIZE + 1024)
        if len(data) != EXPECTED_INTEGRITY_SIZE:
            raise VerifyError(f"downloaded integrityDataV1 size {len(data)} != {EXPECTED_INTEGRITY_SIZE}")
        digest = hashlib.sha256(data).hexdigest()
        if digest != EXPECTED_INTEGRITY_SHA256:
            raise VerifyError(f"downloaded integrityDataV1 sha256 {digest} != expected {EXPECTED_INTEGRITY_SHA256}")
        return data, INTEGRITY_URL
    path = find_integrity_file(explicit, script_dir)
    with open(path, "rb") as fh:
        data = fh.read()
    return data, "file:" + path


def main(argv=None):
    p = argparse.ArgumentParser(
        description="Read-only verifier for macOS Tahoe InstallAssistant.pkg (size + XAR TOC SHA-1 + Apple CNKL integrity data).",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter,
    )
    p.add_argument("pkg_pos", nargs="?", default=None, help="path to InstallAssistant.pkg (positional)")
    p.add_argument("--pkg", dest="pkg_opt", default=None, help="path to InstallAssistant.pkg (overrides positional)")
    p.add_argument("--integrity", default=None,
                   help="path to InstallAssistant.pkg.integrityDataV1 (default: beside this script, then on NMINSTALL USB)")
    p.add_argument("--online", action="store_true",
                   help="fetch the 63 KB integrityDataV1 from Apple's HTTPS CDN into memory (only network option)")
    p.add_argument("--deep", action="store_true",
                   help="also stream all chunks (1,754 x 10 MiB on official pkg) and verify each chunk's SHA-256 (reads ~18.4 GB)")
    p.add_argument("--deep-xar", action="store_true",
                   help="also verify XAR internal per-file archived-checksums (reads all 18.4 GB; optional extra)")
    p.add_argument("--expected-size", type=int, default=EXPECTED_SIZE, help="expected exact file size in bytes")
    p.add_argument("--expected-toc-sha1", default=EXPECTED_TOC_SHA1,
                   help="expected SHA-1 of the compressed XAR table of contents (Apple catalog Digest)")
    # Test/fixture overrides are fenced behind --allow-test-overrides so users cannot accidentally disable Apple pins.
    p.add_argument("--allow-custom-integrity", action="store_true", help=argparse.SUPPRESS)
    p.add_argument("--allow-test-overrides", action="store_true",
                   help="allow non-Apple --expected-size / --expected-toc-sha1 / custom integrity (for testing only)")
    args = p.parse_args(argv)

    script_dir = os.path.dirname(os.path.abspath(__file__))
    test_mode = bool(args.allow_test_overrides)
    custom_expected = test_mode and (args.expected_size != EXPECTED_SIZE or args.expected_toc_sha1.lower() != EXPECTED_TOC_SHA1)
    allow_custom_integrity = test_mode and args.allow_custom_integrity

    if args.allow_custom_integrity and not test_mode:
        print("REFUSED: --allow-custom-integrity requires --allow-test-overrides (testing only).", file=sys.stderr)
        return 2

    if not test_mode and (args.expected_size != EXPECTED_SIZE or args.expected_toc_sha1.lower() != EXPECTED_TOC_SHA1):
        print("REFUSED: custom --expected-size / --expected-toc-sha1 require --allow-test-overrides (testing only).", file=sys.stderr)
        return 2

    pkg = args.pkg_opt or args.pkg_pos or DEFAULT_USB_PKG
    try:
        print(f"[i] Package : {pkg}")
        if not os.path.isfile(pkg):
            raise VerifyError(
                f"package not found: {pkg}\n"
                f"    On Windows pass --pkg D:\\Download\\InstallAssistant.pkg (or the USB drive letter).\n"
                f"    In macOS Recovery mount the USB first, then it defaults to {DEFAULT_USB_PKG}."
            )
        actual_size = os.path.getsize(pkg)
        print(f"[i] Size    : {actual_size:,} bytes")
        if actual_size != args.expected_size:
            raise VerifyError(
                f"file size mismatch: got {actual_size:,}, expected {args.expected_size:,} bytes. "
                "The download is incomplete or corrupted (resume it with curl -C -)."
            )

        print("[1/4] Checking compressed XAR TOC SHA-1 against Apple catalog Digest ...")
        d = toc_digest(pkg)
        if d.lower() != args.expected_toc_sha1.lower():
            raise VerifyError(f"compressed TOC SHA-1 {d} != expected {args.expected_toc_sha1.lower()} (not the expected official pkg)")
        print(f"      OK: {d}")

        print("[2/4] Parsing TOC XML, checking internal TOC checksum and Payload presence ...")
        with open(pkg, "rb") as fh:
            files, heap, toc_ok = read_toc(fh)
        if not toc_ok:
            raise VerifyError("TOC fails its internal checksum stored in the heap")
        names = {f["name"] for f in files}
        if "Payload" not in names and not any(n.endswith("Payload") for n in names):
            raise VerifyError("package TOC has no Payload entry - not a valid InstallAssistant.pkg")
        print(f"      OK: {len(files)} file entries, Payload present, heap offset {heap:,}")

        print("[3/4] Loading and validating Apple integrityDataV1 (CNKL) ...")
        data, source_label = load_integrity(args.integrity, args.online, script_dir)
        if not allow_custom_integrity:
            # ALWAYS pin the integrity data to Apple's real file - never relax this via --no-size-check.
            if len(data) != EXPECTED_INTEGRITY_SIZE:
                raise VerifyError(f"integrity file size {len(data)} != expected {EXPECTED_INTEGRITY_SIZE} ({source_label})")
            h_it = hashlib.sha256(data).hexdigest()
            if h_it != EXPECTED_INTEGRITY_SHA256:
                raise VerifyError(f"integrity file sha256 {h_it} != expected Apple {EXPECTED_INTEGRITY_SHA256} ({source_label})")
        chunks = parse_integrity(data)
        total_chunk_bytes = sum(s for _, s, _ in chunks)
        print(f"      OK: {len(chunks)} chunks, total covered {total_chunk_bytes:,} bytes (from {source_label})")

        # CNKL coverage must always match actual pkg byte size.
        if total_chunk_bytes != actual_size:
            raise VerifyError(
                f"integrity data covers {total_chunk_bytes:,} bytes, which does not match "
                f"the actual pkg file size {actual_size:,} bytes - wrong integrity data for this pkg"
            )

        if args.deep:
            print(f"[4/4] Deep-checking all {len(chunks)} chunk SHA-256 values (reads ~{total_chunk_bytes / (1 << 30):.2f} GiB, please wait) ...")
            bad = []
            done = 0
            last_pct = -10
            with open(pkg, "rb") as fh:
                for idx, (off, size, sha) in enumerate(chunks):
                    fh.seek(off)
                    left = size
                    h = hashlib.sha256()
                    while left:
                        b = fh.read(min(4 << 20, left))
                        if not b:
                            raise VerifyError(f"unexpected EOF at offset {off + (size - left):,}")
                        h.update(b)
                        left -= len(b)
                    done += size
                    if h.digest() != sha:
                        bad.append((idx, off, size))
                    pct = int(done * 100 / total_chunk_bytes) if total_chunk_bytes else 100
                    if pct >= last_pct + 5 or pct == 100:
                        print(f"      ... {pct:3d}% ({done / (1 << 30):.2f} / {total_chunk_bytes / (1 << 30):.2f} GiB), bad chunks so far: {len(bad)}")
                        last_pct = pct
            if bad:
                lines = [
                    f"  chunk #{idx} (10 MiB index): byte range {off}-{off + size - 1} (curl -r {off}-{off + size - 1} ...)"
                    for idx, off, size in bad[:50]
                ]
                raise VerifyError(f"{len(bad)} chunk(s) failed SHA-256! Re-download or repair these ranges:\n" + "\n".join(lines))
            print("      OK: all chunk SHA-256 values match integrityDataV1.")
        else:
            print("[4/4] Not hashing the 18.4 GB payload (pass --deep for complete byte-level verification).")

        if args.deep_xar:
            print("[extra] Verifying XAR archived-checksums ...")
            verify_xar_payload(pkg)
            print("      OK: all XAR archived-checksums match.")

        if test_mode or custom_expected or allow_custom_integrity:
            print("\nRESULT: PASS (TEST OVERRIDE MODE - custom expectations used, NOT a production Apple authenticity result).")
        elif args.deep:
            print("\nRESULT: PASS - FULL byte-for-byte verification PASSED: size, Apple TOC SHA-1, and ALL 1,754 chunk SHA-256 values match Apple's official Tahoe 26.7.5 (25G450) package.")
        else:
            print("\nRESULT: PASS (container verified: exact size + Apple TOC SHA-1 + Apple CNKL authenticity; 18.4 GB payload bytes NOT hashed - add --deep to hash every byte).")
            print("       Container matches Apple's official Tahoe 26.7.5 (25G450) package metadata.")
        return 0
    except VerifyError as e:
        print(f"\nRESULT: FAIL - {e}", file=sys.stderr)
        return 2
    except KeyboardInterrupt:
        print("\nInterrupted by user.", file=sys.stderr)
        return 130


if __name__ == "__main__":
    sys.exit(main())
