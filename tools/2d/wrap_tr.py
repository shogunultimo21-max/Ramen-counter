# 게임 코드 속 한국어 문자열을 tr('…')로 감싸기 (여러 언어 준비)
# 사용: python3 wrap_tr.py game2d.html  → 바꾼 개수와 손으로 할 것(변수 든 `템플릿`) 목록을 출력
# - <script> 안(src 없는 것)만, 주석 · 정규식 · 이미 tr( 안인 것은 건너뜀
# - '…' / "…" 문자열: 한글이 있으면 tr('…')로
# - `…` 템플릿: ${}가 없으면 tr(`…`)로, 있으면 목록에만 남김 (손으로)
import re, sys

HANGUL = re.compile(r'[가-힣]')

def wrap_script(js, report):
    out, i, n = [], 0, len(js)
    stack = []  # 템플릿 안 ${ 깊이 추적: 'tpl' | 'expr'
    last_sig = ''  # 마지막 의미 있는 글자 (정규식 판단용)
    def prev_word():
        m = re.search(r'([A-Za-z_$][\w$]*)\s*$', ''.join(out[-30:]))
        return m.group(1) if m else ''
    count = 0
    while i < n:
        c = js[i]
        # 템플릿 본문 안
        if stack and stack[-1] == 'tpl':
            if c == '\\': out.append(js[i:i+2]); i += 2; continue
            if c == '`': stack.pop(); out.append(c); i += 1; last_sig = '`'; continue
            if js.startswith('${', i): stack.append('expr'); out.append('${'); i += 2; last_sig = '{'; continue
            out.append(c); i += 1; continue
        if stack and stack[-1] == 'expr' and c == '}':
            stack.pop(); out.append(c); i += 1; continue
        # 주석
        if js.startswith('//', i):
            j = js.find('\n', i); j = n if j < 0 else j
            out.append(js[i:j]); i = j; continue
        if js.startswith('/*', i):
            j = js.find('*/', i) + 2
            out.append(js[i:j]); i = j; continue
        # 정규식
        if c == '/' and (last_sig in '(,=:[!&|?{};+-*%<>~^' or last_sig == '' or prev_word() in ('return', 'typeof', 'case')):
            j = i + 1; in_cls = False
            while j < n:
                if js[j] == '\\': j += 2; continue
                if js[j] == '[': in_cls = True
                elif js[j] == ']': in_cls = False
                elif js[j] == '/' and not in_cls: break
                j += 1
            j += 1
            while j < n and js[j].isalpha(): j += 1
            out.append(js[i:j]); i = j; last_sig = '/'; continue
        # 문자열
        if c in '\'"':
            j = i + 1
            while j < n and js[j] != c:
                j += 2 if js[j] == '\\' else 1
            lit = js[i:j+1]
            already = ''.join(out[-3:]).endswith('tr(')
            key_ctx = re.match(r'\s*:', js[j+1:j+3]) and last_sig in '{,'  # { '키': … } 는 그대로
            if HANGUL.search(lit) and not already and not key_ctx:
                out.append('tr(' + lit + ')'); count += 1
            else:
                out.append(lit)
            i = j + 1; last_sig = c; continue
        if c == '`':
            # 템플릿 전체를 미리 훑어 ${ 가 있는지 확인
            j, depth = i + 1, 0
            has_expr = False
            while j < n:
                if js[j] == '\\': j += 2; continue
                if js[j] == '`' and depth == 0: break
                if js.startswith('${', j): has_expr = True
                j += 1
            body = js[i:j+1]
            already = ''.join(out[-3:]).endswith('tr(')
            if HANGUL.search(body) and not has_expr and not already:
                out.append('tr(' + body + ')'); count += 1; i = j + 1; last_sig = '`'; continue
            if HANGUL.search(body) and has_expr:
                report.append(body[:70].replace('\n', ' '))
            stack.append('tpl'); out.append('`'); i += 1; continue
        if not c.isspace(): last_sig = c
        if stack and c == '{' and stack[-1] == 'expr': stack.append('expr')  # 중첩 { } 짝 맞추기
        out.append(c); i += 1
    return ''.join(out), count

src = open(sys.argv[1], encoding='utf-8').read()
parts = re.split(r'(<script>)(.*?)(</script>)', src, flags=re.S)
total, report, res = 0, [], []
k = 0
while k < len(parts):
    if parts[k] == '<script>':
        body, cnt = wrap_script(parts[k+1], report)
        total += cnt; res += ['<script>', body, '</script>']; k += 3
    else:
        res.append(parts[k]); k += 1
out = ''.join(res)
if '--write' in sys.argv: open(sys.argv[1], 'w', encoding='utf-8').write(out)
print('감싼 문자열', total, '/ 손으로 할 템플릿', len(report))
if '--list' in sys.argv:
    for r in report: print(' -', r)
