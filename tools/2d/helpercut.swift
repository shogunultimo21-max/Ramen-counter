// 알바생 세 동작 자르기: helpercut <helper.png> <출력 폴더> — 바깥 흰 배경만 번지듯 지우고(윤곽선에서 멈춤) 같은 틀로 세 장
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let a = CommandLine.arguments, img = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil)!, 0, nil)!
let W = img.width, H = img.height, cs = CGColorSpace(name: CGColorSpace.sRGB)!, K = Double(W) / 1280
var px = [UInt8](repeating: 0, count: W * H * 4)
CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
func mn(_ i: Int) -> Int { Int(min(px[i*4], px[i*4+1], px[i*4+2])) }
var bg = [Bool](repeating: false, count: W * H), q = [Int]()
func seed(_ i: Int) { if !bg[i] && mn(i) > 225 { bg[i] = true; q.append(i) } }
for x in 0..<W { seed(x); seed((H-1) * W + x) }; for y in 0..<H { seed(y * W); seed(y * W + W - 1) }
while let i = q.popLast() { let x = i % W, y = i / W; if x > 0 { seed(i-1) }; if x < W-1 { seed(i+1) }; if y > 0 { seed(i-W) }; if y < H-1 { seed(i+W) } }
// 배경에 닿은 가장자리 한 줄은 밝은 만큼 투명하게 (흰 테두리 방지)
var al = [Double](repeating: 1, count: W * H)
for i in 0..<W*H where bg[i] { al[i] = 0 }
for y in 1..<H-1 { for x in 1..<W-1 { let i = y*W+x; if !bg[i] && (bg[i-1] || bg[i+1] || bg[i-W] || bg[i+W]) { al[i] = min(1, max(0, Double(255 - mn(i)) / 170)) } } }
for i in 0..<W*H { let al1 = al[i]; if al1 < 1 { for k in 0..<3 { px[i*4+k] = UInt8(max(0, min(255, (Double(px[i*4+k]) - 255 * (1 - al1))))) }; px[i*4+3] = UInt8(al1 * 255) } }
let full = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
for (n, cx) in [("helper_idle", 254.0), ("helper_work", 654.0), ("helper_joy", 1050.0)] {
  let r = CGRect(x: (cx - 205) * K, y: 60 * K, width: 410 * K, height: 500 * K).integral, c = full.cropping(to: r)!
  let o = CGContext(data: nil, width: 328, height: 400, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  o.interpolationQuality = .high; o.draw(c, in: CGRect(x: 0, y: 0, width: 328, height: 400))
  let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(a[2])/\(n).png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(d, o.makeImage()!, nil); CGImageDestinationFinalize(d)
}
