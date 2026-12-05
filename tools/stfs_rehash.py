#!/usr/bin/env python3
"""Verify / recompute STFS hash tables for a LIVE/PIRS/CON package (single-level-1 packages, < 0x70E4 blocks).
Usage: stfs_rehash.py verify <pkg>            -> checks every hash against the data
       stfs_rehash.py rehash <pkg> <out>      -> rewrites all hashes (data, level0, level1/top, header hash)
"""
import sys, os, struct, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stfs_list import STFS

def l0_table_backing(s, b):
    if b < 0xAA: return 0
    return (b // 0xAA) * (0xAB << s.sex) + (((b // 0x70E4) + 1) << s.sex)

def l1_table_backing(s):
    return 0xAB << s.sex

def addr(s, backing): return (backing << 12) + s.first_hash_addr

def check(pkg):
    d = bytearray(open(pkg, 'rb').read()); s = STFS(d)
    assert s.total_alloc < 0x70E4
    groups = (s.total_alloc + 0xA9) // 0xAA
    bad = 0; checked = 0
    for b in range(s.total_alloc):
        data = d[s.block_addr(b):s.block_addr(b) + 0x1000]
        ent = addr(s, l0_table_backing(s, b)) + (b % 0xAA) * 0x18
        if hashlib.sha1(data).digest() != bytes(d[ent:ent+20]): bad += 1
        checked += 1
    print(f'level0: {checked} data blocks checked, {bad} mismatches')
    if groups > 1:
        l1 = addr(s, l1_table_backing(s)); badg = 0
        for g in range(groups):
            tb = addr(s, l0_table_backing(s, g * 0xAA)); table = d[tb:tb+0x1000]
            if hashlib.sha1(table).digest() != bytes(d[l1 + g*0x18: l1 + g*0x18 + 20]): badg += 1
        print(f'level1: {groups} table hashes checked, {badg} mismatches')
        top = hashlib.sha1(d[l1:l1+0x1000]).digest()
    else:
        tb = addr(s, 0); top = hashlib.sha1(d[tb:tb+0x1000]).digest()
    print('top hash matches header:', top == bytes(d[0x381:0x395]))
    hh = hashlib.sha1(d[0x344:s.first_hash_addr]).digest()
    print('header hash matches:', hh == bytes(d[0x32C:0x340]))
    return s, d, groups

def rehash(pkg, out):
    d = bytearray(open(pkg, 'rb').read()); s = STFS(d)
    groups = (s.total_alloc + 0xA9) // 0xAA
    for b in range(s.total_alloc):
        data = d[s.block_addr(b):s.block_addr(b) + 0x1000]
        ent = addr(s, l0_table_backing(s, b)) + (b % 0xAA) * 0x18
        d[ent:ent+20] = hashlib.sha1(data).digest()
    if groups > 1:
        l1 = addr(s, l1_table_backing(s))
        for g in range(groups):
            tb = addr(s, l0_table_backing(s, g * 0xAA))
            d[l1 + g*0x18: l1 + g*0x18 + 20] = hashlib.sha1(d[tb:tb+0x1000]).digest()
        d[0x381:0x395] = hashlib.sha1(d[l1:l1+0x1000]).digest()
    else:
        tb = addr(s, 0); d[0x381:0x395] = hashlib.sha1(d[tb:tb+0x1000]).digest()
    d[0x32C:0x340] = hashlib.sha1(d[0x344:s.first_hash_addr]).digest()
    open(out, 'wb').write(d)
    print('rehashed ->', out)

if __name__ == '__main__':
    if sys.argv[1] == 'verify': check(sys.argv[2])
    elif sys.argv[1] == 'rehash': rehash(sys.argv[2], sys.argv[3]); check(sys.argv[3])
