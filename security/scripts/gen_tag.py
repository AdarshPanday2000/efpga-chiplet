#!/usr/bin/env python3
"""SipHash-2-4 tag over [version][0][bitstream bytes].
  python3 gen_tag.py selftest
  python3 gen_tag.py <bitstream.hex> <tag.hex> <version> [WORDS=4098]"""
import sys
M = (1 << 64) - 1
KEY = 0x0f0e0d0c0b0a09080706050403020100

def rotl(x, n): return ((x << n) | (x >> (64 - n))) & M

def siphash24(key, data):
    k0, k1 = key & M, key >> 64
    v0 = k0 ^ 0x736f6d6570736575; v1 = k1 ^ 0x646f72616e646f6d
    v2 = k0 ^ 0x6c7967656e657261; v3 = k1 ^ 0x7465646279746573
    def rnd():
        nonlocal v0, v1, v2, v3
        v0 = (v0 + v1) & M; v1 = rotl(v1, 13); v1 ^= v0; v0 = rotl(v0, 32)
        v2 = (v2 + v3) & M; v3 = rotl(v3, 16); v3 ^= v2
        v0 = (v0 + v3) & M; v3 = rotl(v3, 21); v3 ^= v0
        v2 = (v2 + v1) & M; v1 = rotl(v1, 17); v1 ^= v2; v2 = rotl(v2, 32)
    n = len(data)
    padded = data + bytes(7 - n % 8) + bytes([n & 0xff])
    for i in range(0, len(padded), 8):
        m = int.from_bytes(padded[i:i+8], 'little')
        v3 ^= m; rnd(); rnd(); v0 ^= m
    v2 ^= 0xff
    for _ in range(4): rnd()
    return v0 ^ v1 ^ v2 ^ v3

if sys.argv[1] == 'selftest':
    t = siphash24(KEY, bytes(range(15)))
    print(hex(t)); assert t == 0xa129ca6149be45e5, 'siphash broken'; print('selftest OK')
else:
    hexf, out, ver = sys.argv[1], sys.argv[2], int(sys.argv[3])
    words = int(sys.argv[4]) if len(sys.argv) > 4 else 4098
    body = bytes(int(l, 16) for l in open(hexf).read().split())[:(words - 2) * 4]
    assert len(body) == (words - 2) * 4, f'need {(words-2)*4} bytes, got {len(body)}'
    t = siphash24(KEY, ver.to_bytes(4, 'big') + bytes(4) + body)
    open(out, 'w').write(f'{t >> 32:08x}\n{t & 0xffffffff:08x}\n')
    print(f'version {ver}: tag = {t:016x} -> {out}')
