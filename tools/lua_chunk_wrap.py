import os, re, sys, json, hashlib, shutil
DEFAULT = ['ui/coop8/kit_options.lua', 'ui/coop8/gun_icons.lua', 'ui/coop8/weapon_classes.lua']
LIMIT = 1800
PART = 1200
HDR = re.compile('^    ([A-Za-z_]\\w*) = \\{\\s*$')
END = re.compile('^    \\}(,?)\\s*$')
STR = re.compile('"((?:[^"\\\\]|\\\\.)*)"|\\\'((?:[^\\\'\\\\]|\\\\.)*)\\\'')
KEY = re.compile('(?<![\\w."\\\'])([A-Za-z_]\\w*)\\s*=(?!=)')
NUM = re.compile('(?<![\\w.])(-?\\d+\\.\\d+|-?\\d+)(?![\\w.])')

def sha(b):
    return hashlib.sha256(b).hexdigest().upper()

def strip_comments(s):
    s = re.sub('--\\[(=*)\\[.*?\\]\\1\\]', ' ', s, flags=re.S)
    return re.sub('--[^\\n]*', ' ', s)

def consts(text):
    t = strip_comments(text)
    c = set()
    for m in STR.finditer(t):
        c.add('s:' + (m.group(1) if m.group(1) is not None else m.group(2)))
    t2 = STR.sub('""', t)
    for m in KEY.finditer(t2):
        if m.group(1) not in ('function', 'return', 'end', 'local', 'then', 'do'):
            c.add('s:' + m.group(1))
    for m in NUM.finditer(t2):
        c.add('n:' + m.group(1))
    return c

def split(text):
    lines = text.split('\n')
    out = []
    i = 0
    while i < len(lines):
        m = HDR.match(lines[i].rstrip('\r'))
        if m:
            j = i + 1
            while j < len(lines) and (not END.match(lines[j].rstrip('\r'))):
                j += 1
            if j >= len(lines):
                raise SystemExit('no closer for subtable %s' % m.group(1))
            out.append((m.group(1), i, j))
            i = j + 1
            continue
        i += 1
    return (lines, out)
ENTRY = re.compile('^        (\\[|[A-Za-z_]\\w*\\s*=)')

def parts_of(body):
    starts = [k for k, l in enumerate(body) if ENTRY.match(l.rstrip('\r'))]
    for k, l in enumerate(body):
        s = l.rstrip('\r').strip()
        if s and (not s.startswith('--')) and l.startswith('        ') and (not l.startswith('         ')) and (k not in starts):
            raise SystemExit('unkeyed or odd entry line, cannot split safely: %r' % s[:80])
    groups = []
    cur = []
    cur_c = set()
    cuts = sorted(set(starts + [len(body)]))
    pre = body[:cuts[0]] if cuts else body
    cur = list(pre)
    for i in range(len(cuts) - 1):
        ent = body[cuts[i]:cuts[i + 1]]
        c = consts('\n'.join(ent))
        if cur_c and len(cur_c | c) > PART:
            groups.append(cur)
            cur = []
            cur_c = set()
        cur += ent
        cur_c |= c
    groups.append(cur)
    return groups

def wrap_text(text):
    lines, subs = split(text)
    if '(function() return {' in text or '(function() local t = {}' in text:
        raise SystemExit('already wrapped')
    if not re.search('(?m)^return \\{\\s*$', text):
        raise SystemExit('not a "return {" data file')
    cr = '\r' if lines[0].endswith('\r') else ''
    shape = []
    for name, a, b in reversed(subs):
        m = END.match(lines[b].rstrip('\r'))
        comma = m.group(1)
        body = lines[a + 1:b]
        if len(consts('\n'.join(body))) <= LIMIT:
            new = ['    %s = (function() return {%s' % (name, cr)] + body + ['    } end)()%s%s' % (comma, cr)]
            shape.append('%s' % name)
        else:
            gs = parts_of(body)
            new = ['    %s = (function() local t = {}%s' % (name, cr), '        for _, p in ipairs({%s' % cr]
            for gl in gs:
                new += ['            (function() return {%s' % cr] + gl + ['            } end)(),%s' % cr]
            new += ['        }) do for k, v in pairs(p) do t[k] = v end end%s' % cr, '        return t end)()%s%s' % (comma, cr)]
            shape.append('%s x%d' % (name, len(gs)))
        lines[a:b + 1] = new
    return ('\n'.join(lines), list(reversed(shape)))

def chunk_counts(wrapped):
    out = []
    stack = []
    ls = wrapped.split('\n')
    for k, l in enumerate(ls):
        s = l.rstrip('\r')
        if s.endswith('(function() return {'):
            stack.append(k)
        elif re.match('^\\s*\\} end\\)\\(\\),?$', s) and stack:
            a = stack.pop()
            out.append(len(consts('\n'.join(ls[a + 1:k]))))
    return out

def report(rel, text):
    lines, subs = split(text)
    inside = set()
    rows = []
    for name, a, b in subs:
        c = consts('\n'.join(lines[a + 1:b]))
        rows.append((name, len(c), b - a - 1))
        inside.update(range(a, b + 1))
    main = consts('\n'.join((l for k, l in enumerate(lines) if k not in inside)))
    return (len(consts(text)), rows, len(main))

def main():
    a = sys.argv
    arg = lambda k, d=None: a[a.index(k) + 1] if k in a else d
    mod = arg('--mod-dir')
    files = (arg('--files') or ','.join(DEFAULT)).split(',')
    if '--count' in a or '--wrap' in a or '--wrap-to' in a:
        plan = []
        bad = []
        for rel in files:
            p = os.path.join(mod, rel.replace('/', os.sep))
            if not os.path.exists(p):
                print('skip (absent) %s' % rel)
                continue
            raw = open(p, 'rb').read()
            text = raw.decode('utf-8')
            total, rows, mainc = report(rel, text)
            if total > LIMIT:
                w, shape = wrap_text(text)
                cc = chunk_counts(w)
                worst = max(cc + [mainc])
                desc = 'wrapped as %s; chunks %s' % (', '.join(shape), cc)
            else:
                worst = total
                desc = 'no wrap needed'
            print('%-32s %8d B  unwrapped %5d constants | %s | worst %d %s' % (rel, len(raw), total, desc, worst, 'OK' if worst <= LIMIT else 'OVER %d' % LIMIT))
            if worst > LIMIT:
                bad.append(rel)
            if total > LIMIT:
                plan.append((rel, p, raw, text))
        if '--count' in a:
            sys.exit(1 if bad else 0)
        if bad:
            print('REFUSED: a subtable alone is over %d constants: %s' % (LIMIT, ', '.join(bad)))
            sys.exit(2)
        if '--wrap-to' in a:
            dst = arg('--wrap-to')
            for rel, p, raw, text in plan:
                w, _ = wrap_text(text)
                q = os.path.join(dst, rel.replace('/', os.sep))
                os.makedirs(os.path.dirname(q), exist_ok=True)
                open(q, 'wb').write(w.encode('utf-8'))
                print('wrapped copy %s' % q)
            sys.exit(0)
        st = arg('--state')
        if os.path.exists(st):
            print('REFUSED: state %s exists (unwrap first)' % st)
            sys.exit(2)
        sd = st + '.orig'
        os.makedirs(sd, exist_ok=True)
        rec = []
        for rel, p, raw, text in plan:
            w, subs = wrap_text(text)
            wb = w.encode('utf-8')
            o = os.path.join(sd, rel.replace('/', '__'))
            open(o, 'wb').write(raw)
            rec.append({'rel': rel, 'path': p, 'orig': o, 'orig_sha': sha(raw), 'wrapped_sha': sha(wb), 'subtables': list(subs)})
        json.dump(rec, open(st, 'w'), indent=1)
        for r, (rel, p, raw, text) in zip(rec, plan):
            open(p, 'wb').write(wrap_text(text)[0].encode('utf-8'))
            print('LUAWRAP wrapped %s (%s)' % (rel, ', '.join(r['subtables'])))
        print('LUAWRAP WRAPPED %d file(s) | state %s' % (len(rec), st))
        sys.exit(0)
    if '--unwrap' in a:
        st = arg('--state')
        if not os.path.exists(st):
            print('LUAWRAP nothing to unwrap (no state)')
            sys.exit(0)
        rec = json.load(open(st))
        fail = 0
        for r in rec:
            cur = open(r['path'], 'rb').read() if os.path.exists(r['path']) else b''
            if sha(cur) == r['orig_sha']:
                print('LUAWRAP %s already original' % r['rel'])
                continue
            if sha(cur) != r['wrapped_sha']:
                print('LUAWRAP %s CHANGED since the wrap (not ours any more): left as is' % r['rel'])
                fail += 1
                continue
            shutil.copyfile(r['orig'], r['path'])
            if sha(open(r['path'], 'rb').read()) != r['orig_sha']:
                print('LUAWRAP %s restore MISMATCH' % r['rel'])
                fail += 1
                continue
            print('LUAWRAP %s restored' % r['rel'])
        if fail:
            print('LUAWRAP UNWRAP INCOMPLETE (%d)' % fail)
            sys.exit(1)
        os.replace(st, st + '.done')
        print('LUAWRAP UNWRAPPED')
        sys.exit(0)
    print('see README.md')
    sys.exit(2)
if __name__ == '__main__':
    main()
