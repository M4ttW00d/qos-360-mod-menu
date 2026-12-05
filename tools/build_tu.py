#!/usr/bin/env python3
"""Build a hooked copy of QoS Title Update 2: same-length hook in english/patch_mp.ff's _globallogic.gsc, then rehash the STFS package."""
import sys, os, zlib, struct, re, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stfs_list import STFS
import stfs_rehash

HOOK_OLD = b'// hack to allow maps with no scripts to run correctly'
HOOK_NEW = b'thread maps\\_vehicle::init();'

def rawfile_span(raw, name):
    pat = re.compile(rb'\xff\xff\xff\xff(.{4})\xff\xff\xff\xff' + re.escape(name.encode()) + rb'\x00', re.S)
    ms = list(pat.finditer(raw)); assert len(ms) == 1, (name, len(ms))
    ln = struct.unpack('>I', ms[0].group(1))[0]; start = ms[0].end()
    assert raw[start+ln:start+ln+1] == b'\x00'
    return start, ln

def mod_patch_ff(ff):
    hdr = ff[:0x1c]; dsize = struct.unpack('>I', hdr[4:8])[0]
    z = zlib.decompressobj(); raw = z.decompress(ff[0x1c:]); assert z.eof and len(raw) == dsize
    s, l = rawfile_span(raw, 'maps/mp/gametypes/_globallogic.gsc')
    gl = raw[s:s+l]; assert gl.count(HOOK_OLD) == 1
    new = HOOK_NEW + b' ' * (len(HOOK_OLD) - len(HOOK_NEW)); assert len(new) == len(HOOK_OLD)
    raw2 = raw[:s] + gl.replace(HOOK_OLD, new) + raw[s+l:]; assert len(raw2) == dsize
    comp = zlib.compress(raw2, 9)
    out = hdr + comp
    assert len(out) <= len(ff), f'recompressed patch_mp.ff too big: {len(out)} > {len(ff)}'
    out += b'\0' * (len(ff) - len(out))
    # verify
    z2 = zlib.decompressobj(); back = z2.decompress(out[0x1c:]); assert z2.eof and back == raw2
    print(f'patch_mp.ff: hook installed, recompressed {len(comp)} bytes (orig stream {len(ff)-0x1c}), padded to {len(out)}')
    return out

def main(tu_in, tu_out):
    d = bytearray(open(tu_in, 'rb').read()); s = STFS(d)
    files = s.files()
    target = None
    for f in files:
        if f['name'] == 'patch_mp.ff' and f['parent'] >= 0 and files[f['parent']]['name'] == 'english':
            target = f
    assert target and target['consecutive']
    orig_ff = s.extract(target)
    new_ff = mod_patch_ff(orig_ff)
    assert len(new_ff) == target['size']
    # write block by block
    for i in range(target['blocks']):
        chunk = new_ff[i*0x1000:(i+1)*0x1000]
        a = s.block_addr(target['start'] + i)
        d[a:a+len(chunk)] = chunk
    tmp = tu_out + '.unhashed'
    open(tmp, 'wb').write(d)
    stfs_rehash.rehash(tmp, tu_out)
    os.remove(tmp)
    # verify by re-reading
    d2 = open(tu_out, 'rb').read(); s2 = STFS(d2)
    f2 = [f for f in s2.files() if f['name'] == 'patch_mp.ff' and s2.files()[f['parent']]['name'] == 'english'][0]
    got = s2.extract(f2); assert got == new_ff
    z = zlib.decompressobj(); raw = z.decompress(got[0x1c:])
    st, ln = rawfile_span(raw, 'maps/mp/gametypes/_globallogic.gsc')
    assert HOOK_NEW in raw[st:st+ln] and HOOK_OLD not in raw[st:st+ln]
    open(tu_out + '.extracted_globallogic.gsc', 'wb').write(raw[st:st+ln])
    # everything else in the package must be unchanged
    same = sum(1 for f in files if not f['directory'] and f is not target and s.extract(f) == s2.extract([g for g in s2.files() if g['name']==f['name'] and g['parent']==f['parent']][0]))
    print(f'other files unchanged: {same}/{sum(1 for f in files if not f["directory"])-1}')
    print('new header hash:', d2[0x32C:0x340].hex().upper())
    print('md5', hashlib.md5(d2).hexdigest(), tu_out)

if __name__ == '__main__': main(sys.argv[1], sys.argv[2])
