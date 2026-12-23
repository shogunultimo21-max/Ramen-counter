// 손님 동작 시트(가로 cols × 세로 rows, 흰 바탕 + 나무 카운터)를 같은 크기 프레임으로 자르기
// custcut <sheet.png> <outDir> <cols> <rows> <counterY(칸 안, 원본 px)> <band(카운터 아래로 남길 px)> <outW> name1 name2 ...
// - 칸마다 똑같은 네모로 잘라서 프레임끼리 위치가 맞음 (움직임용)
// - 위·옆에서 흰 바탕을 지움, 카운터 윗선 아래 띠에서는 나무색만 지움(손·그릇은 남김), 그 아래는 버림
// - 출력: 프레임 PNG + 마지막 줄에 「line=…」(출력 그림 안 카운터 윗선 높이)
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 9, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("usage"); exit(1) }
let outDir = a[2], cols = Int(a[3])!, rows = Int(a[4])!, counterY = Int(a[5])!, band = Int(a[6])!, outW = Int(a[7])!
let names = Array(a.dropFirst(8))
let W = img.width, H = img.height, cs = CGColorSpaceCreateDeviceRGB()
var px = [UInt8](repeating: 0, count: W * H * 4)
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
let cw = W / cols, ch = H / rows, inset = 6
let fw = cw - inset * 2, fh = counterY + band
for (k, name) in names.enumerated() where name != "-" {
  let c = k % cols, r = k / cols, x0 = c * cw + inset, y0 = r * ch + (r > 0 ? Int(ProcessInfo.processInfo.environment["YOFF"] ?? "0")! : 0) // YOFF: 아랫줄 카운터가 어긋났을 때
  func at(_ x: Int, _ y: Int) -> (Int, Int, Int) { let i = ((y0 + y) * W + x0 + x) * 4; return (Int(px[i]), Int(px[i + 1]), Int(px[i + 2])) }
  let N = fw * fh
  var bg = [Bool](repeating: false, count: N)
  // 흰 바탕: 위·왼쪽·오른쪽 가장자리에서 채우기 (카운터 윗선 위만)
  var st: [Int] = []
  for x in 0..<fw { st.append(x) }
  for y in 0..<counterY { st.append(y * fw); st.append(y * fw + fw - 1) }
  while let i = st.popLast() {
    if bg[i] { continue }
    let x = i % fw, y = i / fw
    if y >= counterY - 2 { continue }
    let p = at(x, y); if 765 - p.0 - p.1 - p.2 > 36 { continue }
    bg[i] = true
    if x > 0 { st.append(i - 1) }; if x < fw - 1 { st.append(i + 1) }; if y > 0 { st.append(i - fw) }; if y < fh - 1 { st.append(i + fw) }
  }
  // 위 가장자리에 걸친 윗줄 카운터 조각(YOFF로 올려 자른 경우) 지우기
  let topCut = r > 0 ? max(20, 8 - Int(ProcessInfo.processInfo.environment["YOFF"] ?? "0")!) : 20
  for y in 0..<min(topCut, fh) { for x in 0..<fw { bg[y * fw + x] = true } } // 머리는 이보다 아래에 있음
  // 카운터 띠: 나무색(주황 갈색) 지움 — 살구색 손·흰 그릇·남색 옷은 남음
  for y in max(0, counterY - 4)..<fh { for x in 0..<fw {
    let p = at(x, y), i = y * fw + x
    let wood = p.2 < 125 && p.0 - p.2 > 70 && p.0 > 110 && p.1 > 100 && p.1 < 180 // 나무 (초록 성분이 높음) — 빨간 그릇 테(초록 낮음)는 남김
    let shadow = p.0 < 180 && p.0 - p.2 > 30 && p.1 >= 28 && p.1 < 130 // 그릇·손 아래 그림자 (카운터 띠에서만)
    if wood || shadow { bg[i] = true }
  } }
  // 카운터 띠의 흰 틈(칸 사이 흰 여백): 옆·아래 가장자리에서 이어진 흰색만 지움 (흰 그릇은 가장자리와 안 이어져 남음)
  var st2: [Int] = []
  for y in max(0, counterY - 4)..<fh { st2.append(y * fw); st2.append(y * fw + fw - 1) }
  for x in 0..<fw { st2.append((fh - 1) * fw + x) }
  var seen2 = [Bool](repeating: false, count: N)
  while let i = st2.popLast() {
    if seen2[i] { continue }; seen2[i] = true
    let x = i % fw, y = i / fw
    if y < counterY - 4 { continue }
    let p = at(x, y), white = 765 - p.0 - p.1 - p.2 < 40
    if !(white || bg[i]) { continue }
    bg[i] = true
    if x > 0 { st2.append(i - 1) }; if x < fw - 1 { st2.append(i + 1) }; if y > 0 { st2.append(i - fw) }; if y < fh - 1 { st2.append(i + fw) }
  }
  var out = [UInt8](repeating: 0, count: N * 4)
  for i in 0..<N where !bg[i] {
    let x = i % fw, y = i / fw, p = at(x, y)
    var nearBg = false
    for j in [x > 0 ? i - 1 : -1, x < fw - 1 ? i + 1 : -1, y > 0 ? i - fw : -1, y < fh - 1 ? i + fw : -1] where j >= 0 && bg[j] { nearBg = true }
    let al = nearBg ? 0.75 : 1.0
    out[i * 4] = UInt8(Double(p.0) * al); out[i * 4 + 1] = UInt8(Double(p.1) * al); out[i * 4 + 2] = UInt8(Double(p.2) * al); out[i * 4 + 3] = UInt8(255 * al)
  }
  let cctx = CGContext(data: &out, width: fw, height: fh, bitsPerComponent: 8, bytesPerRow: fw * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let oh = Int(Double(fh) * Double(outW) / Double(fw))
  let o = CGContext(data: nil, width: outW, height: oh, bitsPerComponent: 8, bytesPerRow: outW * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  o.interpolationQuality = .high
  o.draw(cctx.makeImage()!, in: CGRect(x: 0, y: 0, width: outW, height: oh))
  let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(outDir)/\(name).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, o.makeImage()!, nil); CGImageDestinationFinalize(dest)
  print("ok", name, outW, "x", oh)
}
print("line=\(Int(Double(counterY) * Double(outW) / Double(fw)))")
