// 등급별 가게 배경을 지금 배경(front.jpg)과 같은 자리로 맞추기
// gradebg <기준 front.jpg> <출력 폴더> <이름>=<그림.png> ...
// 작업대(양쪽 그림이 똑같은 부분)의 윤곽선이 가장 잘 겹치는 가로·세로 배율과 위치를 찾은 뒤 1920x1071 로 저장
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let a = CommandLine.arguments
struct Im { let w: Int, h: Int; var p: [UInt8] }
func load(_ f: String, _ w: Int? = nil, _ h: Int? = nil) -> Im {
  let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: f) as CFURL, nil)!, i = CGImageSourceCreateImageAtIndex(s, 0, nil)!
  let W = w ?? i.width, H = h ?? i.height
  var p = [UInt8](repeating: 0, count: W * H * 4)
  let c = CGContext(data: &p, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high; c.draw(i, in: CGRect(x: 0, y: 0, width: W, height: H)); return Im(w: W, h: H, p: p)
}
func edges(_ m: Im) -> [Float] {
  var g = [Float](repeating: 0, count: m.w * m.h), e = g
  for i in 0..<m.w * m.h { g[i] = Float(m.p[i*4]) * 0.3 + Float(m.p[i*4+1]) * 0.6 + Float(m.p[i*4+2]) * 0.1 }
  for y in 1..<m.h-1 { for x in 1..<m.w-1 { let i = y * m.w + x; e[i] = min(90, abs(g[i+1] - g[i-1]) + abs(g[i+m.w] - g[i-m.w])) } }
  return e
}
let SW = 1280, SH = 714
let base = edges(load(a[1], SW, SH))
for arg in a[3...] {
  let kv = arg.split(separator: "=").map(String.init), big = load(kv[1]), e = edges(load(kv[1], SW, SH))
  // 출력 (x,y) → 그림 (x*sx+ox, y*sy+oy)
  func score(_ v: [Double]) -> Double {
    var s = 0.0
    for y in stride(from: 462, to: 690, by: 2) { for x in stride(from: 6, to: 1240, by: 2) {
      let b = base[y * SW + x]; if b < 14 { continue }
      let u = Double(x) * v[0] + v[1], w = Double(y) * v[2] + v[3], x0 = Int(u), y0 = Int(w)
      if x0 < 0 || y0 < 0 || x0 >= SW - 1 || y0 >= SH - 1 { continue }
      let fx = Float(u - Double(x0)), fy = Float(w - Double(y0)), i = y0 * SW + x0
      s += Double(b * ((e[i] * (1-fx) + e[i+1] * fx) * (1-fy) + (e[i+SW] * (1-fx) + e[i+SW+1] * fx) * fy))
    } }
    return s
  }
  var best = [1.0, 0.0, 1.0, 0.0], bs = -1.0
  for kx in stride(from: 0.99, through: 1.035, by: 0.0015) { for oy in stride(from: -4.0, through: 8.0, by: 1.0) { let s = score([kx, 0, 1, oy]); if s > bs { bs = s; best = [kx, 0, 1, oy] } } }
  var st = [0.002, 2.0, 0.004, 2.0]
  for _ in 0..<9 { for _ in 0..<4 { for k in 0..<4 { for d in [-1.0, 1.0] {
    var t = best; t[k] += d * st[k]
    if k == 0 { t[1] -= d * st[0] * 620 }; if k == 2 { t[3] -= d * st[2] * 570 }
    let s = score(t); if s > bs { bs = s; best = t } } } }; st = st.map { $0 / 1.8 } }
  print(kv[0], best.map { String(format: "%.4f", $0) }, "겹침", Int(bs / score([1, 0, 1, 0]) * 100), "%")
  let W = 1920, H = 1071, q = Double(big.w) / Double(SW), qy = Double(big.h) / Double(SH)
  var out = [UInt8](repeating: 255, count: W * H * 4)
  // 오른쪽·아래 끝은 그림이 모자라지 않게 마지막 구간만 살짝 늘림
  func fit(_ v: Double, _ s: Double, _ o: Double, _ full: Double, _ knee: Double) -> Double {
    let end = full * s + o; if v <= knee || end <= full { return max(0, v * s + o) }
    let k = knee * s + o; return k + (v - knee) / (full - knee) * (full - 0.6 - k) }
  for y in 0..<H { for x in 0..<W {
    var c = [0.0, 0.0, 0.0]
    for sy in [0.25, 0.75] { for sx in [0.25, 0.75] {
      let u = fit((Double(x) + sx) / 1.5, best[0], best[1], 1280, 1212) * q - 0.5, v = fit((Double(y) + sy) / 1.5, best[2], best[3], 714, 690) * qy - 0.5
      let x0 = min(max(Int(u), 0), big.w - 2), y0 = min(max(Int(v), 0), big.h - 2), fx = min(max(u - Double(x0), 0), 1), fy = min(max(v - Double(y0), 0), 1), i = (y0 * big.w + x0) * 4, r = big.w * 4
      for k in 0..<3 { c[k] += (Double(big.p[i+k]) * (1-fx) + Double(big.p[i+4+k]) * fx) * (1-fy) + (Double(big.p[i+r+k]) * (1-fx) + Double(big.p[i+r+4+k]) * fx) * fy }
    } }
    for k in 0..<3 { out[(y * W + x) * 4 + k] = UInt8(min(255, c[k] / 4 + 0.5)) }
  } }
  let cg = CGContext(data: &out, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
  let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(a[2])/\(kv[0]).jpg") as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(d, cg, [kCGImageDestinationLossyCompressionQuality: 0.84] as CFDictionary); CGImageDestinationFinalize(d)
}
