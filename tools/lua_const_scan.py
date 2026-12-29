import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lua_chunk_wrap as lcw
a = sys.argv
arg = lambda k, d=None: a[a.index(k) + 1] if k in a else d
mod = arg('--mod-dir')
files = [f for f in (arg('--files') or '').split(',') if f]
k = 0
for rel in files:
    p = os.path.join(mod, rel.replace('/', os.sep))
    if not os.path.isfile(p):
        continue
    text = open(p, 'rb').read().decode('utf-8', 'replace')
    if '(function() return {' in text:
        worst = max(lcw.chunk_counts(text) or [0])
    else:
        worst = len(lcw.consts(text))
    if worst > lcw.LIMIT:
        k += 1
        print('SUSPECT %s %d of %d' % (rel, worst, lcw.LIMIT))
print('LUASCAN %d files, %d suspect(s)' % (len(files), k))
