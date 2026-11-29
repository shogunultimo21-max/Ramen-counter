# 변수가 든 `템플릿` 속 한국어를 tr('… {0} …', { 0: 식 })로 (wrap_tr.py 다음 단계)
# - HTML 없는 문장: 템플릿 전체를 한 문장으로
# - HTML 있는 템플릿: 태그 사이 글(텍스트 노드)과 한글 속성값만 문장으로 → 번역 사전에 HTML이 안 들어감
# 사용: python3 wrap_tpl.py game2d.html [--write]
import re, sys

HANGUL = re.compile(r'[가-힣]')
INLINE = re.compile(r'</?(?:b|i|s|em|small|u)>|<br>')  # 속성 없는 글자 꾸밈 태그

def scan_template(js, i):
    """js[i] == '`' → (parts, end) parts = [('raw', s) | ('expr', code)]"""
    parts, buf, j, n = [], [], i + 1, len(js)
    while j < n:
        c = js[j]
        if c == '\\': buf.append(js[j:j+2]); j += 2; continue
        if c == '`': break
        if js.startswith('${', j):
            if buf: parts.append(('raw', ''.join(buf))); buf = []
            k, depth = j + 2, 1
            while k < n and depth:  # ${ … } 끝 찾기 (안의 문자열·템플릿 건너뜀)
                ch = js[k]
                if ch in '\'"':
                    q = ch; k += 1
                    while k < n and js[k] != q: k += 2 if js[k] == '\\' else 1
                elif ch == '`':
                    _, k = scan_template(js, k)
                elif ch == '{': depth += 1
                elif ch == '}': depth -= 1
                k += 1
            parts.append(('expr', js[j+2:k-1])); j = k; continue
        buf.append(c); j += 1
    if buf: parts.append(('raw', ''.join(buf)))
    return parts, j

def q(s):  # 템플릿 원문(이스케이프 그대로)을 작은따옴표 문자열로: 따옴표·줄바꿈만 처리
    s = re.sub(r"(?<!\\)'", "\\'", s)
    return "'" + s.replace('\n', '\\n') + "'"

def sentence(parts):
    """[('raw'|'expr')] 한 덩어리 → ${tr('…{0}…', {…})} 또는 원래대로"""
    raw = ''.join(p[1] for p in parts if p[0] == 'raw')
    if not HANGUL.search(raw): return None
    key, args = [], []
    for kind, v in parts:
        if kind == 'raw': key.append(v.replace('{', '{{').replace('}', '}}') if False else v)
        else: key.append('{%d}' % len(args)); args.append(v)
    k = ''.join(key)
    lead = re.match(r'^\s*', k).group(); trail = re.search(r'\s*$', k).group()
    core = k[len(lead):len(k) - len(trail)] if trail else k[len(lead):]
    call = 'tr(' + q(core) + (', { ' + ', '.join('%d: %s' % (i, a) for i, a in enumerate(args)) + ' }' if args else '') + ')'
    return lead + '${' + call + '}' + trail

def rebuild(parts):
    return ''.join(v if kind == 'raw' else '${' + v + '}' for kind, v in parts)

def convert_template(parts):
    parts = [(k, convert_code(v) if k == 'expr' else v) for k, v in parts]
    raw_all = ''.join(v for k, v in parts if k == 'raw')
    if not HANGUL.search(raw_all): return rebuild(parts), 0
    if '<' not in raw_all:  # 순수 문장
        s = sentence(parts); return (s if s else rebuild(parts)), 1
    # HTML: 태그 밖 글 = 텍스트 노드, 태그 안 = 그대로 (한글 속성값만 감쌈)
    out, node, cnt = [], [], 0
    def flush():
        nonlocal cnt
        if not node: return
        s = sentence(node)
        if s: out.append(s); cnt += 1
        else: out.append(rebuild(node))
        node.clear()
    in_tag = False
    for kind, v in parts:
        if kind == 'expr':
            if in_tag: out.append('${' + v + '}')
            else: node.append(('expr', v))
            continue
        i = 0
        while i < len(v):
            if not in_tag:
                j = v.find('<', i)
                if j < 0: node.append(('raw', v[i:])); break
                if j > i: node.append(('raw', v[i:j]))
                m = INLINE.match(v, j)
                if m:  # 문장 속 굵게·줄바꿈 등은 문장에 포함 (번역할 때 한 문장으로 보이게)
                    node.append(('raw', m.group(0))); i = m.end(); continue
                flush(); in_tag = True; i = j
            else:
                j = v.find('>', i)
                seg = v[i:] if j < 0 else v[i:j+1]
                def attr(m):
                    nonlocal cnt
                    if HANGUL.search(m.group(2)): cnt += 1; return m.group(1) + '"${tr(' + q(m.group(2)) + ')}"'
                    return m.group(0)
                seg = re.sub(r'(\w[\w-]*=)"([^"$]*)"', attr, seg)
                out.append(seg)
                if j < 0: break
                in_tag = False; i = j + 1
    flush()
    return ''.join(out), cnt

total = 0
def convert_code(js):
    """JS 코드 안의 템플릿을 찾아 변환 (주석·문자열·정규식은 그대로)"""
    global total
    out, i, n, last = [], 0, len(js), ''
    while i < n:
        c = js[i]
        if js.startswith('//', i):
            j = js.find('\n', i); j = n if j < 0 else j; out.append(js[i:j]); i = j; continue
        if js.startswith('/*', i):
            j = js.find('*/', i) + 2; out.append(js[i:j]); i = j; continue
        if c in '\'"':
            j = i + 1
            while j < n and js[j] != c: j += 2 if js[j] == '\\' else 1
            out.append(js[i:j+1]); i = j + 1; last = c; continue
        if c == '/' and (last in '(,=:[!&|?{};+-*%<>~^' or last == ''):
            j, cls = i + 1, False
            while j < n:
                if js[j] == '\\': j += 2; continue
                if js[j] == '[': cls = True
                elif js[j] == ']': cls = False
                elif js[j] == '/' and not cls: break
                j += 1
            j += 1
            while j < n and js[j].isalpha(): j += 1
            out.append(js[i:j]); i = j; last = '/'; continue
        if c == '`':
            parts, end = scan_template(js, i)
            body, cnt = convert_template(parts)
            total += cnt
            # 이미 통째로 tr(`…`)였던 템플릿 안을 문장별로 감쌌으면 바깥 tr( ) 은 걷어냄
            if '${tr(' in body and ''.join(out[-3:]).endswith('tr(') and js[end + 1:end + 2] == ')':
                tail = ''.join(out); tail = tail[:-3]; out = [tail]
                out.append('`' + body + '`'); i = end + 2; last = ')'; continue
            out.append('`' + body + '`'); i = end + 1; last = '`'; continue
        if not c.isspace(): last = c
        out.append(c); i += 1
    return ''.join(out)

src = open(sys.argv[1], encoding='utf-8').read()
res = re.sub(r'(<script>)(.*?)(</script>)', lambda m: m.group(1) + convert_code(m.group(2)) + m.group(3), src, flags=re.S)
print('감싼 문장', total)
if '--write' in sys.argv: open(sys.argv[1], 'w', encoding='utf-8').write(res)
if '--diff' in sys.argv:
    import difflib
    for l in difflib.unified_diff(src.split('\n'), res.split('\n'), lineterm='', n=0):
        if l.startswith('+') and not l.startswith('+++'): print(l[:260])
