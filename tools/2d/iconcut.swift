// 손그림 아이콘 묶음(흰 바탕)에서 아이콘 하나씩 잘라 투명 PNG로: iconcut <sheet.png> <outDir> <size> name=x,y,w,h ... (이름 끝에 ! = 안쪽 흰 부분 그대로: 하얀 손 등)
// - 네모 가장자리에서 흰 바탕을 지움 (+ 안쪽에 갇힌 넓은 흰 부분도: 자물쇠 고리 안, 바리케이드 다리 사이 등)
// - 옆 칸에서 삐져 들어온 작은 조각(가장자리에 닿은 작은 덩어리)은 버림
// - 흰 바탕과 섞인 가장자리는 반투명으로 (어두운 배경에서도 흰 테가 안 보이게)
// - 그림만 남게 다듬어 정사각형 가운데에 놓고 size×size로 저장
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 5 else { print("usage: iconcut sheet outDir size name=x,y,w,h ..."); exit(1) }
guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("cannot read"); exit(1) }
let outDir = a[2], size = Int(a[3])!
let W = img.width, H = img.height, cs = CGColorSpaceCreateDeviceRGB()
var px = [UInt8](repeating: 0, count: W * H * 4)
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

for spec in a.dropFirst(4) {
  let parts = spec.split(separator: "="), keepHoles = parts[0].hasSuffix("!"), name = String(parts[0]).replacingOccurrences(of: "!", with: ""), n = parts[1].split(separator: ",").map { Int($0)! }
  let bx = max(0, n[0]), by = max(0, n[1]), bw = min(n[2], W - bx), bh = min(n[3], H - by)
  func rgb(_ x: Int, _ y: Int) -> (Int, Int, Int) { let i = ((by + y) * W + bx + x) * 4; return (Int(px[i]), Int(px[i + 1]), Int(px[i + 2])) }
  func whiteness(_ x: Int, _ y: Int) -> Int { let c = rgb(x, y); return (255 - c.0) + (255 - c.1) + (255 - c.2) } // 0 = 새하얀
  let N = bw * bh
  var bg = [Bool](repeating: false, count: N)
  // 1) 가장자리에서 흰 바탕 채우기
  var st: [Int] = []
  for x in 0..<bw { st.append(x); st.append((bh - 1) * bw + x) }
  for y in 0..<bh { st.append(y * bw); st.append(y * bw + bw - 1) }
  while let i = st.popLast() {
    if bg[i] { continue }
    let x = i % bw, y = i / bw
    if whiteness(x, y) > (keepHoles ? 14 : 60) { continue } // 하얀 그림(!)은 새하얀 것만 바탕으로
    bg[i] = true
    if x > 0 { st.append(i - 1) }; if x < bw - 1 { st.append(i + 1) }; if y > 0 { st.append(i - bw) }; if y < bh - 1 { st.append(i + bw) }
  }
  // 2) 안쪽에 갇힌 넓은 흰 부분
  var seen = [Bool](repeating: false, count: N)
  let minHole = N / 260
  for s in 0..<N where !keepHoles && !bg[s] && !seen[s] && whiteness(s % bw, s / bw) <= 24 {
    var comp: [Int] = [], q = [s]; seen[s] = true
    while let i = q.popLast() {
      comp.append(i); let x = i % bw, y = i / bw
      for j in [x > 0 ? i - 1 : -1, x < bw - 1 ? i + 1 : -1, y > 0 ? i - bw : -1, y < bh - 1 ? i + bw : -1] where j >= 0 && !seen[j] && !bg[j] && whiteness(j % bw, j / bw) <= 24 { seen[j] = true; q.append(j) }
    }
    if comp.count >= minHole { for i in comp { bg[i] = true } }
  }
  // 3) 그림 덩어리: 가장자리에 닿은 작은 덩어리는 옆 칸 조각이라 버림
  var lab = [Int](repeating: -1, count: N); var sizes: [Int] = [], edge: [Bool] = []
  for s in 0..<N where !bg[s] && lab[s] < 0 {
    let id = sizes.count; var cnt = 0, touch = false, q = [s]; lab[s] = id
    while let i = q.popLast() {
      cnt += 1; let x = i % bw, y = i / bw
      if x == 0 || y == 0 || x == bw - 1 || y == bh - 1 { touch = true }
      for j in [x > 0 ? i - 1 : -1, x < bw - 1 ? i + 1 : -1, y > 0 ? i - bw : -1, y < bh - 1 ? i + bw : -1] where j >= 0 && !bg[j] && lab[j] < 0 { lab[j] = id; q.append(j) }
    }
    sizes.append(cnt); edge.append(touch)
  }
  let total = sizes.reduce(0, +), big = sizes.max() ?? 0
  for i in 0..<N where !bg[i] { let l = lab[i]; if edge[l] && sizes[l] < big / 6 || sizes[l] < max(12, total / 4000) { bg[i] = true } }
  // 4) 알파 + 가장자리 반투명
  var out = [UInt8](repeating: 0, count: N * 4)
  var minX = bw, minY = bh, maxX = -1, maxY = -1
  for i in 0..<N where !bg[i] {
    let x = i % bw, y = i / bw
    var nearBg = false
    for j in [x > 0 ? i - 1 : -1, x < bw - 1 ? i + 1 : -1, y > 0 ? i - bw : -1, y < bh - 1 ? i + bw : -1] where j >= 0 && bg[j] { nearBg = true }
    let c = rgb(x, y); var al = 1.0
    if nearBg { al = min(1, Double(whiteness(x, y)) / 150) }
    if al < 0.04 { continue }
    let f = { (v: Int) -> UInt8 in UInt8(max(0, min(255, (Double(v) - (1 - al) * 255) / al)) * al) } // 흰색 빼고 미리 곱한 색
    out[i * 4] = f(c.0); out[i * 4 + 1] = f(c.1); out[i * 4 + 2] = f(c.2); out[i * 4 + 3] = UInt8(al * 255)
    minX = min(minX, x); minY = min(minY, y); maxX = max(maxX, x); maxY = max(maxY, y)
  }
  guard maxX >= 0 else { print("empty", name); continue }
  let cctx = CGContext(data: &out, width: bw, height: bh, bitsPerComponent: 8, bytesPerRow: bw * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let crop = cctx.makeImage()!.cropping(to: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1))!
  let side = Double(max(crop.width, crop.height)) * 1.04, sc = Double(size) / side
  let o = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  o.interpolationQuality = .high
  let dw = Double(crop.width) * sc, dh = Double(crop.height) * sc
  o.draw(crop, in: CGRect(x: (Double(size) - dw) / 2, y: (Double(size) - dh) / 2, width: dw, height: dh))
  let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(outDir)/\(name).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, o.makeImage()!, nil); CGImageDestinationFinalize(dest)
  print("ok", name, crop.width, "x", crop.height)
}
