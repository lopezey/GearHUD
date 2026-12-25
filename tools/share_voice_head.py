"""Stores the decoding tables that the announcer lines have in common only once.

    python tools/share_voice_head.py <folder with the whole .ogg files>

Every Ogg Vorbis file opens with about 3 KB of tables, the same for lines saved with the same
settings. They go in GearHUD/art/voice.head and the lines keep only their sound. Watcher.gd
joins the two again. A line with tables of its own stays whole. The sound is not touched.
"""
import collections, glob, os, struct, sys

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art")
CRC = []
for n in range(256):
    r = n << 24
    for _ in range(8):
        r = (r << 1) ^ (0x04C11DB7 if r & 0x80000000 else 0)
    CRC.append(r & 0xFFFFFFFF)


def sealed(page):
    """The page with the one serial number all lines share, and its checksum."""
    page = bytearray(page)
    page[14:18] = struct.pack("<I", 1)
    page[22:26] = bytes(4)
    r = 0
    for b in page:
        r = ((r << 8) & 0xFFFFFFFF) ^ CRC[(r >> 24) ^ b]
    page[22:26] = struct.pack("<I", r)
    return bytes(page)


def split(data):
    """The pages up to the end of the third packet, which are the tables, and the rest."""
    pages, packets, at = [], 0, 0
    head = None
    while at < len(data):
        assert data[at:at + 4] == b"OggS"
        lengths = data[at + 27:at + 27 + data[at + 26]]
        size = 27 + len(lengths) + sum(lengths)
        pages.append(sealed(data[at:at + size]))
        at += size
        packets += sum(n < 255 for n in lengths)
        if head is None and packets >= 3:
            assert packets == 3, "sound on the same page as the tables"
            head = len(pages)
    return b"".join(pages[:head]), b"".join(pages[head:])


lines = {os.path.basename(f): split(open(f, "rb").read()) for f in glob.glob(os.path.join(sys.argv[1], "*.ogg"))}
common = collections.Counter(h for h, _ in lines.values()).most_common(1)[0][0]
open(os.path.join(OUT, "voice.head"), "wb").write(common)
for name, (head, sound) in lines.items():
    open(os.path.join(OUT, name), "wb").write(sound if head == common else head + sound)
    print(name, "shares the tables" if head == common else "keeps its own", len(sound))
