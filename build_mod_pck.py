import hashlib
import os
import struct

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
SRC_DIR = os.path.join(BASE_DIR, "src")
OUT_PCK = os.path.join(BASE_DIR, "more_players_12p.pck")

def align(val, alignment):
    rem = val % alignment
    return val if rem == 0 else val + (alignment - rem)

def build_pck():
    entries = []
    for root, _, files in os.walk(SRC_DIR):
        for fn in sorted(files):
            if not fn.endswith(".gd"):
                continue
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, SRC_DIR).replace("\\", "/")
            res_path = "res://" + rel
            raw = open(full, "rb").read()
            md5 = hashlib.md5(raw).digest()
            path_bytes = res_path.encode("utf-8") + b"\x00"
            pad_len = align(len(path_bytes), 4)
            path_bytes += b"\x00" * (pad_len - len(path_bytes))
            entries.append((res_path, path_bytes, raw, md5))

    entries.sort(key=lambda x: x[0])

    # Header: 4 (magic) + 20 (ver, maj, min, patch, flags) + 8 (file_base) + 64 (reserved) + 4 (file_count) = 100 bytes
    dir_size = 100
    for _, path_bytes, _, _ in entries:
        dir_size += 4 + len(path_bytes) + 8 + 8 + 16 + 4
    file_base = align(dir_size, 16)

    cur_ofs = 0
    file_records = []
    payload = bytearray()
    for res_path, path_bytes, raw, md5 in entries:
        file_records.append((res_path, path_bytes, cur_ofs, len(raw), md5))
        payload.extend(raw)
        aligned_next = align(len(payload), 16)
        payload.extend(b"\x00" * (aligned_next - len(payload)))
        cur_ofs = len(payload)

    with open(OUT_PCK, "wb") as f:
        f.write(b"GDPC")
        f.write(struct.pack("<IIIIIQ", 2, 4, 1, 1, 0, file_base))
        f.write(b"\x00" * 64)
        f.write(struct.pack("<I", len(file_records)))
        for _, path_bytes, ofs, sz, md5 in file_records:
            f.write(struct.pack("<I", len(path_bytes)))
            f.write(path_bytes)
            f.write(struct.pack("<QQ", ofs, sz))
            f.write(md5)
            f.write(struct.pack("<I", 0))
        cur_pos = f.tell()
        if cur_pos < file_base:
            f.write(b"\x00" * (file_base - cur_pos))
        f.write(payload)

    print(f"Built {OUT_PCK} ({os.path.getsize(OUT_PCK)} bytes, {len(file_records)} scripts)")

if __name__ == "__main__":
    build_pck()
