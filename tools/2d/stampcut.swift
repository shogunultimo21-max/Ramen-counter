// 종이에 찍힌 도장 묶음에서 잉크만 남기기: stampcut <sheet.png> <outDir> <size> name=x,y,w,h ...
// 종이색(네 모서리 평균)과 다른 만큼을 잉크 진하기(알파)로 바꾸고, 색은 종이를 뺀 잉크색으로 → 어떤 배경에 올려도 도장처럼 보임
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count >= 5, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("usage: stampcut sheet outDir size name=x,y,w,h ..."); exit(1) }
let outDir = a[2], size = Int(a[3])!, W = img.width, H = img.height, cs = CGColorSpaceCreateDeviceRGB()
var px = [UInt8](repeating: 0, count: W * H * 4)
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
func at(_ x: Int, _ y: Int) -> (Double, Double, Double) { let i = (y * W + x) * 4; return (Double(px[i]), Double(px[i + 1]), Double(px[i + 2])) }
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
for spec in a.dropFirst(4) {
  let p = spec.split(separator: "="), name = String(p[0]), n = p[1].split(separator: ",").map { Int($0)! }
  let bx = n[0], by = n[1], bw = min(n[2], W - bx), bh = min(n[3], H - by)
  // 이 칸의 종이색: 가장자리 한 줄의 밝은 쪽 평균
  var pr = 0.0, pg = 0.0, pb = 0.0, pc = 0.0
  for k in 0..<bw { for y in [by + 2, by + bh - 3] { let c = at(bx + k, y); if c.0 + c.1 + c.2 > 600 { pr += c.0; pg += c.1; pb += c.2; pc += 1 } } }
  pr /= max(pc, 1); pg /= max(pc, 1); pb /= max(pc, 1)
  var out = [UInt8](repeating: 0, count: bw * bh * 4)
  var minX = bw, minY = bh, maxX = -1, maxY = -1
  for y in 0..<bh { for x in 0..<bw {
    let c = at(bx + x, by + y)
    let d = max(pr - c.0, pg - c.1, pb - c.2) // 종이보다 어두운 정도
    var al = (d - 18) / 110; al = max(0, min(1, al))
    if al < 0.03 { continue }
    // 종이를 뺀 잉크색 (곱하기 섞기의 역): ink = c / paper
    let ir = min(255, c.0 / max(pr, 1) * 255), ig = min(255, c.1 / max(pg, 1) * 255), ib = min(255, c.2 / max(pb, 1) * 255)
    let i = (y * bw + x) * 4
    out[i] = UInt8(ir * al); out[i + 1] = UInt8(ig * al); out[i + 2] = UInt8(ib * al); out[i + 3] = UInt8(al * 255)
    minX = min(minX, x); minY = min(minY, y); maxX = max(maxX, x); maxY = max(maxY, y)
  } }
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
  print("ok", name)
}
