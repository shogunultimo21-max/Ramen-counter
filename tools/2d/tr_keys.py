# 번역할 문장 모으기: tr('…') 열쇠 + 고정 HTML 글자 → js2d/lang/keys.txt (한 줄에 하나, 처음 나온 순서)
# 사용: python3 tools/2d/tr_keys.py game2d.html
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
keys = []
def add(k):
    k = k.strip()
    if k and re.search('[가-힣]', k) and k not in keys: keys.append(k)
for m in re.finditer(r"tr\('((?:[^'\\]|\\.)*)'", s): add(m.group(1).replace("\\'", "'").replace('\\n', '\n').replace('\n', '\\n'))
for m in re.finditer(r'tr\("((?:[^"\\]|\\.)*)"', s): add(m.group(1))
for m in re.finditer(r'tr\(`([^`$]*)`', s): add(m.group(1))
html = s[:s.index('<script>')]
html = re.sub(r'<style>.*?</style>', '', html, flags=re.S); html = re.sub(r'<!--.*?-->', '', html, flags=re.S)
for m in re.finditer(r'>([^<>]+)<', html): add(m.group(1))
for m in re.finditer(r'(?:title|aria-label)="([^"]+)"', html): add(m.group(1))
out = sys.argv[2] if len(sys.argv) > 2 else 'js2d/lang/keys.txt'
import os; os.makedirs(os.path.dirname(out), exist_ok=True)
open(out, 'w', encoding='utf-8').write('\n'.join(keys) + '\n')
print('번역할 문장', len(keys), '개 →', out, '/ 글자 수', sum(len(k) for k in keys))
