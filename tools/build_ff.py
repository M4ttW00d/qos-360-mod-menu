#!/usr/bin/env python3
"""Build a modded Quantum of Solace (X360) common_mp.ff with the mod menu installed.

- Replaces the unused single-player script maps/_vehicle.gsc with the menu script (same byte length, padded).
- Replaces one comment in maps/mp/gametypes/_globallogic.gsc with the hook call (same byte length).
- Nothing else in the zone changes, so no header fields need updating.
"""
import sys, zlib, struct, hashlib, os, re

def rawfile_span(raw, name):
    tag = b'\xff\xff\xff\xff' + b'\0\0\0\0' + b'\xff\xff\xff\xff'  # placeholder shape
    pat = re.compile(rb'\xff\xff\xff\xff(.{4})\xff\xff\xff\xff' + re.escape(name.encode()) + rb'\x00', re.S)
    ms = list(pat.finditer(raw))
    assert len(ms) == 1, f'{name}: found {len(ms)} rawfile records'
    m = ms[0]
    ln = struct.unpack('>I', m.group(1))[0]
    start = m.end()
    assert raw[start+ln:start+ln+1] == b'\x00', 'rawfile not NUL terminated as expected'
    return start, ln

def main(orig, menu, out):
    d = open(orig, 'rb').read()
    hdr = d[:0x1c]
    version, dsize = struct.unpack('>II', hdr[:8])
    assert version == 0x1d6, hex(version)
    z = zlib.decompressobj(); raw = z.decompress(d[0x1c:])
    assert z.eof and len(raw) == dsize, (len(raw), dsize)
    print(f'original: {len(d)} bytes, zone {len(raw)} bytes')

    # 1) menu script into maps/_vehicle.gsc slot
    menu_src = open(menu, 'rb').read().replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
    start, ln = rawfile_span(raw, 'maps/_vehicle.gsc')
    assert len(menu_src) <= ln, f'menu too big: {len(menu_src)} > {ln}'
    pad = ln - len(menu_src)
    # Pad with short comment lines, never one giant run of whitespace: the script lexer is a flex scanner and a
    # single token longer than its buffer would be fatal. Each line here is a 40-byte '//' comment token.
    line = b'// ' + b'-' * 35 + b'\r\n'          # 40 bytes
    body = menu_src + b'\r\n'
    while ln - len(body) >= len(line):
        body += line
    body += b'// ' + b'-' * max(0, ln - len(body) - 5) + b'\r\n' if ln - len(body) >= 5 else b' ' * (ln - len(body))
    assert len(body) == ln, (len(body), ln)
    raw = raw[:start] + body + raw[start+ln:]
    print(f'menu installed: {len(menu_src)} bytes into a {ln} byte slot ({pad} bytes padding)')

    # 2) hook in _globallogic.gsc init()
    gstart, gln = rawfile_span(raw, 'maps/mp/gametypes/_globallogic.gsc')
    gl = raw[gstart:gstart+gln]
    old = b'// hack to allow maps with no scripts to run correctly'
    assert gl.count(old) == 1, gl.count(old)
    new = b'thread maps\\_vehicle::init();'
    assert len(new) <= len(old)
    new = new + b' ' * (len(old) - len(new))
    gl2 = gl.replace(old, new)
    assert len(gl2) == gln
    raw = raw[:gstart] + gl2 + raw[gstart+gln:]
    print('hook installed in _globallogic.gsc init()')
    assert len(raw) == dsize

    # 3) recompress
    comp = zlib.compress(raw, 1)
    outd = hdr + comp
    outd += b'\0' * ((-len(outd)) % 32)
    open(out, 'wb').write(outd)
    print(f'written {out}: {len(outd)} bytes')

    # 4) verify by reading back
    d2 = open(out, 'rb').read()
    assert d2[:0x1c] == hdr
    z2 = zlib.decompressobj(); raw2 = z2.decompress(d2[0x1c:])
    assert z2.eof and raw2 == raw
    s, l = rawfile_span(raw2, 'maps/_vehicle.gsc')
    slot = raw2[s:s+l]
    assert slot.startswith(menu_src)
    rest = slot[len(menu_src):]
    assert re.fullmatch(rb'(\r\n)?(// -*\r\n)* *', rest), 'padding is not made of short comment lines'
    assert max(len(t) for t in re.findall(rb'[ \t\r\n]+', slot)) < 200, 'a whitespace run is too long'
    gs, gl_ = rawfile_span(raw2, 'maps/mp/gametypes/_globallogic.gsc')
    assert new in raw2[gs:gs+gl_]
    # the rest of the zone must be byte-identical to the original
    z3 = zlib.decompressobj(); raw0 = z3.decompress(d[0x1c:])
    diff = [i for i in range(0, len(raw0), 1<<20) if raw0[i:i+(1<<20)] != raw2[i:i+(1<<20)]]
    print('verify: zone identical except menu slot + hook:', 'yes' if all((s <= i+(1<<20) and i <= s+l) or (gs <= i+(1<<20) and i <= gs+gl_) for i in diff) else 'NO')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(out + '.extracted_menu.gsc', 'wb').write(raw2[s:s+l])
    open(out + '.extracted_globallogic.gsc', 'wb').write(raw2[gs:gs+gl_])
    for f in (orig, out):
        print(f'md5 {os.path.basename(f)}: {hashlib.md5(open(f,"rb").read()).hexdigest()}')

if __name__ == '__main__':
    main(*sys.argv[1:4])
