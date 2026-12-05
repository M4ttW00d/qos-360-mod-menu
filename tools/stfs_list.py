#!/usr/bin/env python3
"""Minimal STFS (CON/LIVE/PIRS) reader: list files and extract consecutive-block files."""
import struct, sys, os

def rd24le(b, o): return b[o] | (b[o+1] << 8) | (b[o+2] << 16)

class STFS:
    def __init__(self, data):
        self.d = data
        self.magic = data[:4]
        self.header_size = struct.unpack('>I', data[0x340:0x344])[0]
        self.content_type = struct.unpack('>I', data[0x344:0x348])[0]
        self.title_id = data[0x360:0x364].hex()
        self.display_name = data[0x411:0x411+0x80].decode('utf-16-be', 'ignore').split('\0')[0]
        vd = 0x379
        self.block_separation = data[vd+2]
        self.file_table_block_count = struct.unpack('<H', data[vd+3:vd+5])[0]
        self.file_table_block_num = rd24le(data, vd+5)
        self.total_alloc = struct.unpack('>I', data[vd+0x1c:vd+0x20])[0]
        self.sex = (~self.block_separation) & 1   # 1 = two hash tables per group
        self.first_hash_addr = (self.header_size + 0xFFF) & 0xFFFFF000
    def backing(self, block):
        n = (((block + 0xAA) // 0xAA) << self.sex) + block
        if block >= 0xAA: n += ((block + 0x70E4) // 0x70E4) << self.sex
        if block >= 0x70E4: n += 1 << self.sex
        return n
    def block_addr(self, block): return (self.backing(block) << 12) + self.first_hash_addr
    def read_blocks(self, start, count):
        return b''.join(self.d[self.block_addr(start+i):self.block_addr(start+i)+0x1000] for i in range(count))
    def files(self):
        tbl = self.read_blocks(self.file_table_block_num, self.file_table_block_count)
        out = []
        for i in range(0, len(tbl), 0x40):
            e = tbl[i:i+0x40]
            if e[0] == 0: break
            flags = e[0x28]; nlen = flags & 0x3F
            name = e[:nlen].decode('latin1')
            out.append(dict(name=name, directory=bool(flags & 0x80), consecutive=bool(flags & 0x40),
                            blocks=rd24le(e, 0x29), start=rd24le(e, 0x2F),
                            parent=struct.unpack('>h', e[0x32:0x34])[0], size=struct.unpack('>I', e[0x34:0x38])[0]))
        return out
    def extract(self, f):
        assert f['consecutive'], 'non-consecutive file needs hash-chain walking'
        return self.read_blocks(f['start'], f['blocks'])[:f['size']]

if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read()
    s = STFS(d)
    print(f"magic={s.magic} content_type={s.content_type:#x} title={s.title_id} name={s.display_name!r}")
    print(f"header_size={s.header_size:#x} sex={s.sex} filetable blocks={s.file_table_block_count} @ {s.file_table_block_num} total_alloc={s.total_alloc}")
    outdir = sys.argv[2] if len(sys.argv) > 2 else None
    for f in s.files():
        print(f"  {'D' if f['directory'] else 'F'} {f['size']:>10} blocks={f['blocks']:<5} start={f['start']:<6} consec={f['consecutive']} parent={f['parent']} {f['name']}")
        if outdir and not f['directory']:
            os.makedirs(outdir, exist_ok=True)
            try:
                open(os.path.join(outdir, f['name']), 'wb').write(s.extract(f))
            except AssertionError as e:
                print('   !! ', e)
