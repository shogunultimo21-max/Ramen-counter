// 두세 명짜리 손님 시트(가로 3칸, 한 사람 = 두 줄 = 여섯 동작)를 자르기 — custcut의 자동판
// custcut2 <sheet.png> <rows(전체 줄 수)> <outRoot> <outW> <첫 줄 번호>=<이름> ...
// - 줄마다 카운터 윗선과 칸 위쪽 끝을 스스로 찾음 → 여섯 프레임의 카운터 높이가 같음
// - 나무는 가장자리에서 번지듯 지움(윤곽선에서 멈춤) → 주황·노란 옷이나 그을린 손은 남음
// - 출력: <outRoot>/<이름>/{wait,blink,eat,slurp,drink,done}.png + 「이름 line=… h=… top=…」(top = wait 그림의 머리 꼭대기)
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 6, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("usage"); exit(1) }
let rows = Int(a[2])!, outRoot = a[3], outW = Int(a[4])!, cols = 3
let W = img.width, H = img.height, cs = CGColorSpaceCreateDeviceRGB()
var px = [UInt8](repeating: 0, count: W * H * 4)
CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
typealias P = (Int, Int, Int)
func at(_ x: Int, _ y: Int) -> P { let i = (min(max(y, 0), H - 1) * W + min(max(x, 0), W - 1)) * 4; return (Int(px[i]), Int(px[i + 1]), Int(px[i + 2])) }
func sum(_ p: P) -> Int { p.0 + p.1 + p.2 }
func woody(_ p: P) -> Bool { p.0 > 130 && p.0 - p.2 > 35 && p.0 > p.1 && p.1 > p.2 && p.2 < 200 }
func median(_ v: [Int]) -> Int { v.sorted()[v.count / 2] }
let cw = W / cols, ch = H / rows, fw = cw - 16
let side = Int(ProcessInfo.processInfo.environment["SIDE"] ?? "74")! // 나무에 밝은 반사가 있으면 넓힘 (부장님 시트: 140)
let cut = Int(ProcessInfo.processInfo.environment["CUT"] ?? "3")! // 칸마다 테두리가 그려진 시트: 양옆을 이만큼 버림 (36)
let gapUp = Int(ProcessInfo.processInfo.environment["GAPUP"] ?? "58")! // 흰 틈을 찾는 높이 (머리 사이 틈까지: 330)
let names = ["wait", "blink", "eat", "slurp", "drink", "done"]

// 한 줄의 (칸 위쪽 끝, 카운터 윗선, 나무 아래 끝)
func rowGeom(_ r: Int) -> (Int, Int, Int) {
  var tops: [Int] = [], cys: [Int] = [], bots: [Int] = []
  for c in 0..<cols { for dx in [24, 32, cw - 32, cw - 24] {
    let x = c * cw + dx
    var y = r * ch + ch * 2 / 3
    while y < (r + 1) * ch + 60 && !(woody(at(x, y)) && woody(at(x, y + 12)) && woody(at(x, y + 20))) { y += 1 }
    if y >= (r + 1) * ch + 60 { continue }
    var cy = y; while cy > 0 && sum(at(x, cy - 1)) < 700 && y - cy < 8 { cy -= 1 }
    var b = y + 20; while b < H - 1 && woody(at(x, b)) { b += 1 }
    var t = cy - 6; while t > 0 && sum(at(x, t)) > 700 { t -= 1 }
    cys.append(cy); bots.append(b); tops.append(t)
  } }
  return (median(tops), median(cys), median(bots))
}

for arg in a[5...] {
  let kv = arg.split(separator: "="), r0 = Int(kv[0])!, name = String(kv[1])
  let g = [rowGeom(r0), rowGeom(r0 + 1)]
  let up = max(g[0].1 - g[0].0, g[1].1 - g[1].0) - 5, band = min(g[0].2 - g[0].1, g[1].2 - g[1].1) - 4
  let fh = up + band, N = fw * fh
  try? FileManager.default.createDirectory(atPath: "\(outRoot)/\(name)", withIntermediateDirectories: true)
  var topOfWait = 0
  for k in 0..<6 {
    let r = k / 3, x0 = (k % 3) * cw + 8, cy = g[r].1, y0 = cy - up, cl = up // cl = 프레임 안 카운터 윗선
    let first = max(0, g[r].0 + 5 - y0)
    func f(_ i: Int) -> P { at(x0 + i % fw, y0 + i / fw) }
    // 이 칸 나무색 (밝기만 다른 그림자도 같은 색으로 봄)
    var w: [[Int]] = [[], [], []]
    for y in stride(from: cl + 10, to: fh - 4, by: 3) { for x in [18, 24, 30, fw - 30, fw - 24, fw - 18] { let p = f(y * fw + x); if woody(p) { w[0].append(p.0); w[1].append(p.1); w[2].append(p.2) } } }
    let wd = w[0].isEmpty ? (190, 140, 95) : (median(w[0]), median(w[1]), median(w[2]))
    func wood(_ p: P, _ tol: Double, _ lo: Double, _ hi: Double) -> Bool {
      let a = (Double(wd.0), Double(wd.1), Double(wd.2)), q = (Double(p.0), Double(p.1), Double(p.2))
      let k = min(max((a.0 * q.0 + a.1 * q.1 + a.2 * q.2) / (a.0 * a.0 + a.1 * a.1 + a.2 * a.2), lo), hi)
      let d = (q.0 - k * a.0, q.1 - k * a.1, q.2 - k * a.2)
      return d.0 * d.0 + d.1 * d.1 + d.2 * d.2 < tol * tol
    }
    var bg = [Bool](repeating: false, count: N)
    for i in 0..<(first * fw) { bg[i] = true }
    // 1) 흰 바탕: 위·옆에서 번지기 + 팔과 몸 사이 막힌 흰 틈(카운터 바로 위의 새하얀 곳)에서도 번지기
    var st: [Int] = (0..<fw).map { first * fw + $0 }
    for y in first..<cl { st.append(y * fw); st.append(y * fw + fw - 1) }

    while let i = st.popLast() {
      if bg[i] || i / fw >= cl { continue }
      if sum(f(i)) < 735 { continue }
      bg[i] = true
      let x = i % fw; if x > 0 { st.append(i - 1) }; if x < fw - 1 { st.append(i + 1) }; if i >= fw { st.append(i - fw) }; if i + fw < N { st.append(i + fw) }
    }
    // 1.5) 팔과 몸 사이 막힌 흰 틈: 카운터 가까이의 새하얀 덩어리
    var lb = [Bool](repeating: false, count: N)
    for s0 in ((cl - gapUp) * fw)..<((cl - 4) * fw) where !bg[s0] && !lb[s0] && sum(f(s0)) >= 735 {
      var comp = [s0], h = 0; lb[s0] = true; var tot = 0, pure = 0
      while h < comp.count { let i = comp[h]; h += 1; let x = i % fw, v = sum(f(i)); tot += v; if v >= 756 { pure += 1 }
        for j in [x > 0 ? i - 1 : -1, x < fw - 1 ? i + 1 : -1, i - fw, i + fw] where j >= 0 && j < cl * fw && !bg[j] && !lb[j] && sum(f(j)) >= 735 { lb[j] = true; comp.append(j) } }
      let xs = comp.map { $0 % fw }, ys = comp.map { $0 / fw }
      if Double(xs.max()! - xs.min()! + 1) > 2.2 * Double(ys.max()! - ys.min()! + 1) { continue } // 옆으로 납작한 흰 곳은 그릇 안쪽 띠
      let share = Double(pure) / Double(comp.count)
      if ProcessInfo.processInfo.environment["DBG"] != nil && comp.count > (s0 / fw < cl - 58 ? 250 : 60) && share > (s0 / fw < cl - 58 && k == 4 ? 0.8 : 0.25) && tot / comp.count >= 752 { print("  gap", name, names[k], "x", s0 % fw, "n", comp.count, "mean", tot / comp.count, "pure", String(format: "%.2f", share)) }
      if comp.count > (s0 / fw < cl - 58 ? 250 : 60) && share > (s0 / fw < cl - 58 && k == 4 ? 0.8 : 0.25) && tot / comp.count >= 752 { for i in comp { bg[i] = true } }
    } // 흰 셔츠는 새하얀 점이 거의 없어(평균 750 아래) 남음
    // 2) 나무: 아래·옆 가장자리에서 시작해 번지기 (흰 칸 여백도 지나감 · 손은 윤곽선이 막아 줌)
    st = (0..<fw).map { (fh - 1) * fw + $0 }
    for y in cl..<fh { st.append(y * fw); st.append(y * fw + fw - 1) }
    var seen = [Bool](repeating: false, count: N)
    while let i = st.popLast() {
      if seen[i] || i / fw < cl - 1 { continue }; seen[i] = true
      let p = f(i), x = i % fw, edge = x < 24 || x > fw - 25 || i / fw > fh - 6 // 칸 경계선은 색과 상관없이 지움
      if !(edge || wood(p, x < 70 || x > fw - 70 ? 55 : 30, 0.55, 1.45) || ((sum(p) > 740 || (p.0 > 185 && p.0 - p.2 > 45)) && (x < side || x > fw - side))) { continue }
      bg[i] = true
      if x > 0 { st.append(i - 1) }; if x < fw - 1 { st.append(i + 1) }; if i >= fw { st.append(i - fw) }; if i + fw < N { st.append(i + fw) }
    }
    // 3) 카운터 윗선(가는 갈색 줄): 위아래가 모두 지워진 곳만 지우기
    for x in 0..<fw {
      var y = cl - 9
      while y < cl + 9 {
        if bg[y * fw + x] { y += 1; continue }
        var e = y; while e < fh && !bg[e * fw + x] { e += 1 }
        if y > cl - 9 && e - y <= 10 { for v in y..<e { bg[v * fw + x] = true } }
        y = e + 1
      }
    }
    // 3.4) 속이 지워진 김의 옅은 테두리만 남은 것 지우기 (밝고 가는 점선)
    for _ in 0..<4 {
      var kill: [Int] = []
      for y in 2..<(cl - 4) { for x in 2..<(fw - 2) { let i = y * fw + x
        if bg[i] || sum(f(i)) < 560 { continue }
        var c = 0; for dy in -2...2 { for dx in -2...2 where !bg[i + dy * fw + dx] { c += 1 } }
        if c <= 11 { kill.append(i) }
      } }
      if kill.isEmpty { break }; for i in kill { bg[i] = true }
    }
    // 3.5) 옆 가장자리 정리 + 작은 부스러기(1500px 미만) 지우기
    for y in 0..<fh { for x in Array(0..<cut) + Array((fw - cut)..<fw) { bg[y * fw + x] = true } }
    var lab = [Bool](repeating: false, count: N)
    for s in 0..<N where !bg[s] && !lab[s] {
      var comp = [s], h = 0; lab[s] = true
      while h < comp.count { let i = comp[h]; h += 1; let x = i % fw
        for j in [x > 0 ? i - 1 : -1, x < fw - 1 ? i + 1 : -1, i - fw, i + fw] where j >= 0 && j < N && !bg[j] && !lab[j] { lab[j] = true; comp.append(j) } }
      if comp.count < 1500 { for i in comp { bg[i] = true } }
    }
    // 4) 가장자리는 윤곽선 색으로 되돌려 흰 테가 안 남게
    var out = [UInt8](repeating: 0, count: N * 4)
    for i in 0..<N where !bg[i] {
      let x = i % fw, p = f(i); var near = false
      for j in [x > 0 ? i - 1 : -1, x < fw - 1 ? i + 1 : -1, i - fw, i + fw] where j >= 0 && j < N && bg[j] { near = true }
      var al = 1.0, c = (Double(p.0), Double(p.1), Double(p.2))
      if near { al = min(1, max(0.12, Double(765 - sum(p)) / 560)); if i / fw < cl { c = (min(c.0, 95), min(c.1, 65), min(c.2, 58)) } else { al = max(al, 0.6) } }
      out[i * 4] = UInt8(c.0 * al); out[i * 4 + 1] = UInt8(c.1 * al); out[i * 4 + 2] = UInt8(c.2 * al); out[i * 4 + 3] = UInt8(255 * al)
    }
    if k == 0 { topOfWait = (0..<N).first { !bg[$0] && !bg[min(N - 1, $0 + 2)] }.map { $0 / fw } ?? 0 }
    let im = CGContext(data: &out, width: fw, height: fh, bitsPerComponent: 8, bytesPerRow: fw * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
    let oh = fh * outW / fw
    let o = CGContext(data: nil, width: outW, height: oh, bitsPerComponent: 8, bytesPerRow: outW * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    o.interpolationQuality = .high; o.draw(im, in: CGRect(x: 0, y: 0, width: outW, height: oh))
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(outRoot)/\(name)/\(names[k]).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, o.makeImage()!, nil); CGImageDestinationFinalize(dest)
  }
  let s = Double(outW) / Double(fw)
  print(name, "line=\(Int(Double(up) * s)) h=\(fh * outW / fw) top=\(Int(Double(topOfWait) * s)) geom=\(g)")
}
