// 인생라멘 2D — 배경 음악. 직접 쓴 악보를 브라우저가 그 자리에서 연주 (음원 파일 없음 → 저작권·용량 걱정 없음)
// home = 제목·가게 준비 화면: 로파이 「늦은 밤 한 그릇」, open = 영업 중: 시티팝 「불 켜진 골목」
// 가락 읽는 법: 마디는 | 로 나눔, 한 마디 = 8분음표 8칸, '-' = 앞 음 이어짐, '.' = 쉼. 드럼·베이스는 16칸
const Bgm = (() => {
  const SEMI = { c: 0, d: 2, e: 4, f: 5, g: 7, a: 9, b: 11 };
  const midi = s => { const m = /^([a-g])([#b]?)(\d)$/.exec(s); if (!m) throw Error('음 ' + s); return 12 * (+m[3] + 1) + SEMI[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0); };
  const hz = m => 440 * 2 ** ((m - 69) / 12);
  const bars = s => s.trim().split('|').map(b => { const c = b.trim().split(/\s+/), out = []; if (c.length !== 8) throw Error('마디 ' + b); c.forEach((x, i) => { if (x === '-' || x === '.') return; let n = 1; while (c[i + n] === '-') n++; out.push([i * 2, midi(x), n * 2]); }); return out; });
  const ch = s => s.trim().split('|').map(b => b.trim().split(/\s+/).map(c => c.split(',').map(midi)));
  const SONGS = {
    home: { bpm: 78, swing: 0.58, form: [['A', 'gtr', 1], ['B', 'vibes', 1], ['A', 'rhodes', 1], ['B', 'gtr', 1], ['A', null, 0]],
      mel: { A: bars(`. . a4 c5 - e5 d5 c5 | b4 - - g4 - - . a4 | . . f4 a4 - c5 a4 - | . bb4 - g4 a4 - . . | . . d5 f5 - a5 g5 f5 | e5 - - c5 - - eb5 d5 | bb4 - . a4 g4 - f4 - | g4 - - - - . . .`),
        B: bars(`f5 - d5 - c5 - a4 - | c5 - - - . g4 a4 c5 | d5 - bb4 - a4 - f4 - | g4 - - a4 - - . . | f5 - g5 a5 - g5 f5 - | e5 - c5 - d5 - - - | . bb4 d5 f5 - d5 - c5 | c5 - - - - - . .`) },
      ch: { A: ch(`f2,a3,c4,e4,g4 | e2,g3,b3,d4 a2,g3,c#4,e4 | d2,f3,a3,c4,e4 | c2,eb3,g3,bb3 f2,eb3,a3,d4 | bb1,d3,a3,c4,f4 | a1,g3,c4,e4 d2,f#3,c4,eb4 | g2,f3,a3,bb3,d4 | c2,f3,bb3,d4`),
        B: ch(`bb1,d3,a3,c4,f4 | a1,g3,c4,e4 | g2,f3,a3,bb3,d4 | c2,e3,bb3,d4 | bb1,d3,a3,c4,f4 | a1,g3,c4,e4 d2,f#3,c4,e4 | g2,f3,a3,bb3,d4 | c2,f3,bb3,d4`) },
      kick: 'x......x..x.....', snare: '....x.......x...', hat: 'x.x.x.x.x.x.x.xo', shaker: '', bass: [[0, 0, 5], [7, 0, 2], [10, 7, 3], [14, 12, 1]], comp: [[0, 6], [7, 4], [11, 4]], strum: 0, crackle: 1, cut: 6000 },
    open: { bpm: 108, swing: 0.5, form: [['A', 'synth', 1], ['B', 'synth', 1], ['A', 'vibes', 1], ['B', 'synth', 1], ['A', null, 1], ['B', 'gtr', 0]],
      mel: { A: bars(`. f#5 - f#5 e5 - d5 - | e5 - - c#5 - - b4 - | . c#5 - c#5 b4 - a4 - | b4 - - f#4 - - a4 b4 | d5 - d5 - e5 - f#5 - | g5 - f#5 - e5 - d5 - | e5 - - f#5 - - - - | . . a5 - f#5 - d#5 -`),
        B: bars(`b5 - - a5 - - f#5 - | g5 - - f#5 - - e5 - | a5 - - f#5 - - e5 - | f#5 - d5 - b4 - . . | e5 - f#5 g5 - f#5 e5 - | c#5 - - e5 - - a5 - | f#5 - - - - e5 d5 - | e5 - - - - . . .`) },
      ch: { A: ch(`g2,f#3,a3,b3,d4 | a2,g3,b3,c#4,f#4 | f#2,e3,a3,c#4 | b1,d3,a3,c#4,f#4 | e2,g3,b3,d4,f#4 | a2,g3,b3,d4 | d2,f#3,a3,c#4,e4 | b1,d#3,a3,c#4,f#4`),
        B: ch(`g2,f#3,a3,b3,d4 | a2,g3,b3,c#4,f#4 | f#2,e3,a3,c#4 | b1,d3,a3,c#4,f#4 | e2,g3,b3,d4,f#4 | a2,g3,b3,c#4,f#4 | d2,f#3,a3,c#4,e4 | a2,g3,b3,d4`) },
      kick: 'x...x...x...x...', snare: '....x.......x...', hat: '..o...o...o...o.', shaker: 'x.xxx.xxx.xxx.xx', bass: [[0, 0, 2], [3, 0, 1], [4, 12, 1], [6, 0, 2], [8, 7, 2], [10, 12, 1], [12, 0, 2], [14, 10, 1]], comp: [[0, 3], [6, 2], [10, 5]], strum: 2, crackle: 0, cut: 12000 },
  };

  function band(ctx, out, S) {
    const SR = ctx.sampleRate, bank = {}, W = 2 * Math.PI, rnd = () => Math.random() * 2 - 1;
    const mk = (sec, fn) => { const b = ctx.createBuffer(1, Math.ceil(SR * sec), SR), d = b.getChannelData(0); fn(d); let p = 0; for (const x of d) p = Math.max(p, Math.abs(x)); const n = d.length, fd = SR * 0.02; for (let i = 0; i < n; i++) d[i] *= (n - i < fd ? (n - i) / fd : 1) / (p || 1); return b; };
    const add = (d, m, at, parts) => { const f = hz(m); for (const [r, a, dec] of parts) { if (f * r > SR * 0.45) continue; const w = W * f * r / SR; for (let i = 0; i < d.length; i++) { const t = i / SR; d[i] += a * Math.sin(w * i) * Math.exp(-t * dec) * Math.min(1, t / at); } } };
    const string = (d, m, damp, bright, pickAt) => { const T = SR / hz(m), sm = Math.max(0.12, 0.5 - Math.max(0, m - 52) * 0.011), N = Math.floor(T - sm), fr = T - sm - N, n = N + 1, ex = new Float32Array(n), y = new Float32Array(d.length); let lp = 0, prev = 0;
      for (let k = 0; k < 2; k++) for (let i = 0; i < n; i++) { lp += bright * (rnd() - lp); ex[i] = lp; } const pk = Math.max(1, Math.round(n * pickAt)); let mean = 0; for (const x of ex) mean += x / n;
      for (let i = 0; i < d.length; i++) { const e = i < n ? ex[i] - mean - 0.9 * (ex[(i + pk) % n] - mean) : 0, a = i >= N ? y[i - N] : 0, b = i > N ? y[i - N - 1] : 0, z = a + fr * (b - a); y[i] = e + damp * ((1 - sm) * z + sm * prev); prev = z; d[i] = y[i]; } };
    const MAKE = {
      rhodes: m => mk(3.2, d => { const w = W * hz(m) / SR; for (let i = 0; i < d.length; i++) { const t = i / SR, e = Math.min(1, t / 0.004) * (0.75 * Math.exp(-t * 1.3) + 0.25 * Math.exp(-t * 6)); d[i] = e * Math.sin(w * i + 0.95 * Math.exp(-t * 3) * Math.sin(w * i)) + 0.07 * Math.exp(-t * 14) * Math.min(1, t / 0.002) * Math.sin(w * 7.02 * i); } }),
      vibes: m => mk(3, d => { add(d, m, 0.003, [[1, 1, 1.5], [4, 0.16, 6], [9.9, 0.04, 22]]); for (let i = 0; i < d.length; i++) d[i] *= 1 + 0.18 * Math.sin(W * 5.2 * i / SR); }),
      gtr: m => mk(2.4, d => { string(d, m, 0.9975, 0.33, 0.2); let l = 0; for (let i = 0; i < d.length; i++) { l += 0.42 * (d[i] - l); d[i] = Math.tanh(l * 1.4); } }), // 깨끗한 일렉 기타
      bass: m => mk(1.6, d => add(d, m, 0.006, [[1, 1, 1.6], [2, 0.5, 3], [3, 0.24, 5], [4, 0.12, 8], [5, 0.06, 12]])),
      synth: m => mk(2.6, d => { const f = hz(m); for (const dt of [0.997, 1, 1.0032]) for (let n = 1; n < 12 && f * n < 9000; n++) { const w = W * f * dt * n / SR; for (let i = 0; i < d.length; i++) { const t = i / SR; d[i] += Math.sin(w * i + dt * 90) / n * Math.exp(-(n - 1) * (0.22 + Math.min(0.5, t * 0.8))) * Math.min(1, t / 0.018) * Math.exp(-t * 0.9); } } }),
      pad: m => mk(4.5, d => { const f = hz(m); for (const dt of [0.996, 1.0041]) for (const n of [1, 2, 3, 4]) { const w = W * f * dt * n / SR; for (let i = 0; i < d.length; i++) { const t = i / SR; d[i] += Math.sin(w * i + n + dt * 50) / n ** 1.8 * Math.min(1, t / 0.5); } } }),
      kick: () => mk(0.4, d => { let ph = 0; for (let i = 0; i < d.length; i++) { const t = i / SR; ph += W * (47 + 95 * Math.exp(-t * 38)) / SR; d[i] = Math.sin(ph) * Math.exp(-t * 9) + 0.12 * rnd() * Math.exp(-t * 350); } }),
      snare: () => mk(0.28, d => { let l = 0, h = 0; for (let i = 0; i < d.length; i++) { const t = i / SR, n = rnd(); l += 0.55 * (n - l); h += 0.1 * (l - h); d[i] = 0.75 * (l - h) * Math.exp(-t * 19) + 0.55 * Math.sin(W * (185 * t)) * Math.exp(-t * 26); } }),
      hat: () => mk(0.07, d => { let l = 0; for (let i = 0; i < d.length; i++) { const n = rnd(); l += 0.6 * (n - l); d[i] = (n - l) * Math.exp(-i / SR * 75); } }),
      open: () => mk(0.26, d => { let l = 0; for (let i = 0; i < d.length; i++) { const n = rnd(); l += 0.6 * (n - l); d[i] = (n - l) * Math.exp(-i / SR * 15); } }),
      shaker: () => mk(0.09, d => { let l = 0; for (let i = 0; i < d.length; i++) { const n = rnd(), t = i / SR; l += 0.45 * (n - l); d[i] = (n - l) * Math.min(1, t / 0.018) * Math.exp(-t * 48); } }),
    };
    const STEP = { rhodes: 3, vibes: 3, gtr: 2, bass: 3, synth: 3, pad: 4 };
    const base = (k, m) => (STEP[k] ? Math.round(m / STEP[k]) * STEP[k] : 0), make = (k, m) => (bank[k + base(k, m)] ??= MAKE[k](base(k, m)));
    const get = (k, m) => { return [make(k, m), STEP[k] ? 2 ** ((m - base(k, m)) / 12) : 1]; };
    // 믹서: 악기 → 따뜻한 필터 → 살짝 눌러 주는 컴프레서
    const mix = ctx.createGain(), lp = ctx.createBiquadFilter(), comp = ctx.createDynamicsCompressor(), send = ctx.createGain(), rev = ctx.createConvolver(), cho = ctx.createGain();
    lp.type = 'lowpass'; lp.frequency.value = S.cut; lp.Q.value = 0.4; comp.threshold.value = -20; comp.ratio.value = 2.5; comp.attack.value = 0.015; comp.release.value = 0.2;
    mix.connect(lp).connect(comp).connect(out);
    const ir = ctx.createBuffer(2, SR * 1.3 | 0, SR); for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); let l = 0; for (let i = 0; i < d.length; i++) { const t = i / SR; l += (0.6 * Math.exp(-t * 2) + 0.05) * (rnd() - l); d[i] = l * Math.exp(-t * 5.5); } } rev.buffer = ir; send.connect(rev).connect(mix);
    for (const [pan, rate, base] of [[-0.8, 0.55, 0.011], [0.8, 0.71, 0.014]]) { const dl = ctx.createDelay(0.05), o = ctx.createOscillator(), g = ctx.createGain(), p = ctx.createStereoPanner(), v = ctx.createGain(); dl.delayTime.value = base; o.frequency.value = rate; g.gain.value = 0.0022; v.gain.value = 0.45; p.pan.value = pan; o.connect(g).connect(dl.delayTime); o.start(); cho.connect(dl).connect(v).connect(p).connect(mix); } // 넓게 퍼지는 코러스
    const play = (k, m, t, vol, { pan = 0, wet = 0.12, len = 0, chorus = 0, rel = 0.05 } = {}) => {
      const [buf, rate] = get(k, m), s = ctx.createBufferSource(), g = ctx.createGain(), p = ctx.createStereoPanner(), w = ctx.createGain(); s.buffer = buf; s.playbackRate.value = rate; g.gain.setValueAtTime(vol, t); p.pan.value = pan; w.gain.value = wet;
      s.connect(g).connect(p).connect(mix); p.connect(w).connect(send); if (chorus) { const c = ctx.createGain(); c.gain.value = chorus; g.connect(c).connect(cho); }
      s.start(t); if (len) { g.gain.setValueAtTime(vol, t + len); g.gain.setTargetAtTime(0, t + len, rel); s.stop(t + len + rel * 7); }
    };
    return Object.assign(play, { make, has: (k, m) => !!bank[k + base(k, m)], id: (k, m) => k + base(k, m) });
  }
  const total = S => S.form.length * 8;
  function playBar(H0, S, n, t, o = {}) { // n번째 마디를 t초에 예약. 돌려주는 값 = 마디 길이(초)
    const [part, lead, drums] = S.form[Math.floor(n / 8) % S.form.length], b = n % 8, st = 60 / (S.bpm * (o.fast ?? 1)) / 4, at = i => t + (Math.floor(i / 2) * 2 + (i % 2 ? S.swing * 2 : 0)) * st, h = () => (Math.random() - 0.5) * 0.008, r = () => 0.88 + Math.random() * 0.24;
    const up = o.up ?? 0, H = (k, m, ...a) => H0(k, m ? m + up : 0, ...a); // 지역별 높이
    const cs = S.ch[part][b], C = i => cs[cs.length > 1 && i >= 8 ? 1 : 0], fill = b === 7, id = S.id;
    const steps = (s, fn) => [...s].forEach((c, i) => { if (c !== '.') fn(i, c); });
    if (drums) steps(S.kick, i => H('kick', 0, at(i), id === 'open' ? 0.33 : id === 'home' ? 0.36 : 0.22, { wet: 0.02 }));
    if (drums) steps(S.snare, i => H('snare', 0, at(i) + (id === 'home' ? 0.012 : 0), (id === 'open' ? 0.26 : 0.2) * r(), { wet: 0.14 }));
    if (fill && drums) { H('snare', 0, at(14), 0.1, { wet: 0.14 }); H('snare', 0, at(15), 0.13, { wet: 0.14 }); }
    steps(S.hat, (i, c) => H(c === 'o' ? 'open' : 'hat', 0, at(i) + h(), (c === 'o' ? 0.1 : i % 4 ? 0.09 : 0.12) * r(), { pan: 0.25, wet: 0.04 }));
    steps(S.shaker, i => H('shaker', 0, at(i) + h(), (i % 4 === 2 ? 0.1 : 0.055) * r(), { pan: -0.35, wet: 0.05 }));
    for (const [i, iv, len] of S.bass) { const root = C(i)[0]; let m = root + iv; if (iv === 10) { const nx = S.ch[part][(b + 1) % 8][0][0]; m = nx + (nx > root ? -1 : 1); } while (m > 55) m -= 12; H('bass', m, at(i), (id === 'open' ? 0.17 : 0.19) * r(), { wet: 0.01, len: len * st * 0.92, rel: 0.03 }); }
    for (const [i, len] of S.comp) C(i).slice(1).forEach((m, k) => H('rhodes', m, at(i) + k * 0.006 + h(), (id === 'home' ? 0.1 : 0.085) * (i ? 0.8 : 1) * r(), { pan: -0.2, chorus: 0.7, wet: 0.14, len: len * st }));
    C(0).slice(1).forEach(m => H('pad', m, t, id === 'open' ? 0.022 : 0.016, { len: 15 * st, rel: 0.2, chorus: 0.6, wet: 0.2 }));
    if (S.strum === 2) for (const i of [2, 3, 6, 7, 10, 11, 14]) C(i).slice(-3).forEach((m, k) => H('gtr', m + 12, at(i) + k * 0.004, (i % 4 === 2 ? 0.13 : 0.07) * r(), { pan: 0.55, len: st * (i % 4 === 2 ? 0.7 : 0.35), rel: 0.015, chorus: 0.4, wet: 0.08 })); // 커팅 기타
    if (lead) for (const [i, m, len] of S.mel[part][b]) { const v = (i % 8 ? 0.92 : 1.05) * r(), T = at(i) + h(), L = len * st * 0.95;
      if (lead === 'gtr') H('gtr', m, T, 0.36 * v, { pan: 0.12, wet: 0.3, len: L, rel: 0.12, chorus: 0.35 });
      if (lead === 'vibes') H('vibes', m, T, 0.22 * v, { pan: 0.15, wet: 0.32, len: L, rel: 0.25 });
      if (lead === 'synth') H('synth', m, T, 0.27 * v, { wet: 0.24, len: L, rel: 0.05, chorus: 0.6 });
      if (lead === 'rhodes') H('rhodes', m, T, 0.2 * v, { pan: 0.1, wet: 0.25, len: L, rel: 0.12, chorus: 0.5 }); }
    return st * 16;
  }
  function crackle(ctx, out) { // 로파이: 옅은 레코드 잡음
    const n = ctx.sampleRate * 9, b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0), s = ctx.createBufferSource(); let l = 0;
    for (let i = 0; i < n; i++) { l += 0.08 * (Math.random() * 2 - 1 - l); d[i] = l * 0.006 + (Math.random() < 0.00006 ? (Math.random() - 0.5) * 0.05 : 0); }
    s.buffer = b; s.loop = true; s.connect(out); s.start();
  }

  // ---- 게임에서 틀기 ----
  const KEY = 'ramen2d-music', LEVEL = 0.62;
  let on = true, ctx = null, duck = null, cur = null, want = 'home', low = false, opt = {}; const decks = {};
  try { on = localStorage.getItem(KEY) !== '0'; } catch (e) { /* 저장 불가 */ }
  function deck(id) { // 곡 하나: 필요한 소리 목록(todo)을 먼저 뽑아 두고 조금씩 만듦 (화면이 끊기지 않게)
    return decks[id] ??= (() => {
      const S = { ...SONGS[id], id }, g = ctx.createGain(), H = band(ctx, g, S), seen = new Set(), todo = []; g.gain.value = 0; g.connect(duck);
      for (let n = 0; n < total(S); n++) playBar((k, m) => { const key = H.id(k, m); if (!seen.has(key)) { seen.add(key); todo.push([k, m]); } }, S, n, 0, opt);
      if (S.crackle) crackle(ctx, g);
      return { id, S, g, H, todo, bar: 0, next: 0 };
    })();
  }
  function build() { // 한 번에 10ms 안팎만
    const t = performance.now(), D = [deck(want), deck(want === 'home' ? 'open' : 'home')];
    for (const d of D) while (d.todo.length && performance.now() - t < 6) d.H.make(...d.todo.shift());
    if (D.some(d => d.todo.length)) setTimeout(build, 30);
  }
  function tick() {
    if (!ctx || ctx.state !== 'running') return;
    const now = ctx.currentTime, id = on ? want : null;
    if (cur?.id !== id) { // 곡 바꾸기: 앞 곡은 스르르 줄이고 새 곡은 처음부터
      if (cur) { cur.g.gain.cancelScheduledValues(now); cur.g.gain.setTargetAtTime(0, now, 0.45); cur = null; }
      if (id && deck(id).todo.length < 1) { cur = deck(id); cur.bar = 0; cur.next = now + 0.5; cur.g.gain.cancelScheduledValues(now); cur.g.gain.setTargetAtTime(LEVEL * (id === 'open' ? 0.75 : 1), now + 0.3, 0.35); }
    }
    if (!cur) return;
    if (cur.next < now) cur.next = now + 0.1; // 화면이 잠들었다 깨면 이어서
    while (cur.next < now + 1.2) { cur.next += playBar(cur.H, cur.S, cur.bar, cur.next, opt); cur.bar++; }
  }
  return {
    // Sound.init() 뒤에 부름. o = 지역별 연주 바꾸기 { up: 반음 올림, fast: 빠르기 }
    start(c, out, o = {}) { if (ctx) return; ctx = c; opt = o; duck = ctx.createGain(); duck.connect(out); build(); setInterval(tick, 200); },
    scene(id, quiet = false) { want = id; if (quiet !== low && ctx) { low = quiet; duck.gain.setTargetAtTime(low ? 0.45 : 1, ctx.currentTime, 0.25); } },
    toggle() { on = !on; try { localStorage.setItem(KEY, on ? '1' : '0'); } catch (e) { /* 저장 불가 */ } tick(); return on; },
    get on() { return on; },
    get now() { return { song: cur?.id ?? null, bar: cur?.bar ?? 0, low, state: ctx?.state ?? null, todo: Object.values(decks).map(d => d.todo.length) }; },
    // 확인용: 곡을 소리 데이터로 만들기
    async render(id, bars = total(SONGS[id]), o = {}) {
      const S = { ...SONGS[id], id }, C = new OfflineAudioContext(2, Math.ceil((bars * 240 / (S.bpm * (o.fast ?? 1)) + 2.5) * 44100), 44100), H = band(C, C.destination, S); let t = 0.08;
      if (S.crackle) crackle(C, C.destination);
      for (let i = 0; i < bars; i++) t += playBar(H, S, i, t, o);
      return C.startRendering();
    },
  };
})();
