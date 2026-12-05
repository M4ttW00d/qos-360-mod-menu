#!/usr/bin/env python3
"""Find which GSC files get compiled in QoS MP and which builtin functions they prove exist."""
import re, os, sys, collections

ROOT = sys.argv[1]  # rawfiles dir
EXTRA = sys.argv[2:]  # extra dirs (map scripts)

def strip(src):
    """Remove comments, strings and /# #/ dev blocks. Strings replaced by "" to keep structure."""
    out = []; i = 0; n = len(src)
    while i < n:
        c = src[i]
        if src.startswith('//', i):
            j = src.find('\n', i); i = n if j < 0 else j; continue
        if src.startswith('/#', i):
            j = src.find('#/', i+2); i = n if j < 0 else j+2; continue
        if src.startswith('/*', i):
            j = src.find('*/', i+2); i = n if j < 0 else j+2; continue
        if c == '"':
            j = i+1
            while j < n and src[j] != '"':
                j += 2 if src[j] == '\\' else 1
            out.append('""'); i = j+1; continue
        out.append(c); i += 1
    return ''.join(out)

def load(path):
    p = os.path.join(ROOT, path.replace('\\','/') + '.gsc')
    if not os.path.exists(p):
        for e in EXTRA:
            q = os.path.join(e, path.replace('\\','/') + '.gsc')
            if os.path.exists(q): p = q; break
    if not os.path.exists(p): return None
    return open(p, 'rb').read().decode('latin1')

KEYWORDS = {'if','else','for','while','switch','case','default','break','continue','return','thread','wait','waittillframeend','self','level','game','undefined','true','false','in','childthread','call'}
defs_re = re.compile(r'(?m)^\s*([A-Za-z_][A-Za-z0-9_]*)\s*\([^()]*\)\s*(?=\{)')
call_re = re.compile(r'(?<![A-Za-z0-9_\]\)])([A-Za-z_][A-Za-z0-9_]*)\s*\(')
path_re = re.compile(r'((?:[A-Za-z_][A-Za-z0-9_]*\\)+[A-Za-z_][A-Za-z0-9_]*)\s*::\s*([A-Za-z_][A-Za-z0-9_]*)')
inc_re = re.compile(r'#include\s+([A-Za-z_][A-Za-z0-9_\\]*)\s*;')
mcall_re = re.compile(r'(?<![A-Za-z0-9_\]\)])([A-Za-z_][A-Za-z0-9_]*)\s*::\s*([A-Za-z_][A-Za-z0-9_]*)')  # not used

roots = [l.strip() for l in open(os.path.join(os.path.dirname(__file__), 'roots.txt'))] if os.path.exists(os.path.join(os.path.dirname(__file__), 'roots.txt')) else []
roots += ['maps\\mp\\gametypes\\dm','maps\\mp\\gametypes\\tdm','maps\\mp\\gametypes\\as','maps\\mp\\gametypes\\koth','maps\\mp\\gametypes\\vs','maps\\mp\\gametypes\\be','maps\\mp\\gametypes\\os','maps\\mp\\gametypes\\_callbacksetup']
for e in EXTRA:
    for dp, dn, fn in os.walk(e):
        for f in fn:
            if f.endswith('.gsc'):
                rel = os.path.relpath(os.path.join(dp, f), e)[:-4].replace('/', '\\')
                roots.append(rel)

compiled = {}
queue = list(dict.fromkeys(roots))
missing = []
while queue:
    p = queue.pop()
    key = p.lower()
    if key in compiled: continue
    src = load(p)
    if src is None: missing.append(p); continue
    s = strip(src)
    compiled[key] = s
    for m in path_re.finditer(s): queue.append(m.group(1))
    for m in inc_re.finditer(s): queue.append(m.group(1))

defined = collections.defaultdict(set)
for k, s in compiled.items():
    for m in defs_re.finditer(s): defined[k].add(m.group(1).lower())
alldefs = set().union(*defined.values()) if defined else set()
includes = {k: [i.lower() for i in inc_re.findall(s)] for k, s in compiled.items()}

builtins = collections.Counter(); where = collections.defaultdict(set)
for k, s in compiled.items():
    # remove path::func occurrences so 'func(' after '::' is not treated as a local call
    s2 = path_re.sub(' ', s)
    s2 = re.sub(r'::\s*[A-Za-z_][A-Za-z0-9_]*', ' ', s2)
    for m in call_re.finditer(s2):
        name = m.group(1); ln = name.lower()
        if ln in KEYWORDS: continue
        if ln in defined[k]: continue
        if any(ln in defined.get(i, set()) for i in includes[k]): continue
        if ln in alldefs:  # defined somewhere else but not included: treat as suspicious local
            where['?'+ln].add(k); continue
        builtins[ln] += 1; where[ln].add(k)

print("COMPILED FILES (%d):" % len(compiled))
for k in sorted(compiled): print("  ", k)
print("\nMISSING referenced files:", missing)
print("\nBUILTINS confirmed (%d):" % len(builtins))
print(' '.join(sorted(builtins)))
print("\nSUSPICIOUS (defined elsewhere, not included):", sorted(w for w in where if w.startswith('?')))
open(os.path.join(os.path.dirname(__file__), 'builtins_confirmed.txt'), 'w').write('\n'.join(sorted(builtins)) + '\n')
open(os.path.join(os.path.dirname(__file__), 'compiled_files.txt'), 'w').write('\n'.join(sorted(compiled)) + '\n')
