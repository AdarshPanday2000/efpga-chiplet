from pathlib import Path

out = Path("security/build")
configs = [0x00E4AAAA, 0x01E45555, 0x02E4AAAA, 0x03E46666]

def make_packet(version, words, name):
    packet = [version, 0] + words
    data = b"".join(w.to_bytes(4, "big") for w in packet[2:])
    (out / f"{name}_config.hex").write_text(
        "".join(f"{b:02x}\n" for b in data))
    (out / f"{name}_packet.hex").write_text(
        "".join(f"{w:08x}\n" for w in packet))
    print(name, [f"{w:08x}" for w in packet])

make_packet(1, configs, "tile_v1")
make_packet(2, configs, "tile_v2")

bad = configs.copy()
bad[2] = 0x01E4AAAA  # Wrong tile ID: tile 10 position contains tile 01
make_packet(2, bad, "tile_bad_v2")
