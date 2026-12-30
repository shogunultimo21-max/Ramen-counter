// 단골 그림 다듬기: lineclean <카운터 윗선 y> file.png ...  (FILL=1 소매 채우기: toku·yoshie / NOGAP=1 흰 틈 그대로: misaki/eat — 하얀 김이 지워져서)
// 1) 몸 바깥에 남은 탁자 선(가로·세로 가는 줄) 지우기  2) 팔과 몸 사이의 흰 틈을 투명하게  3) 윤곽선 안쪽인데 비어 있는 소매를 위쪽 옷 색으로 채우기
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let L = Int(CommandLine.arguments[1])!
for f in CommandLine.arguments.dropFirst(2) {
  let im = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: f) as CFURL, nil)!, 0, nil)!
  let W = im.width, H = im.height; var p = [UInt8](repeating: 0, count: W*H*4)
  let c = CGContext(data: &p, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(im, in: CGRect(x:0,y:0,width:W,height:H))
  func A(_ x:Int,_ y:Int)->Int { x<0||x>=W||y<0||y>=H ? 0 : Int(p[(y*W+x)*4+3]) }
  func clear(_ i: Int) { for k in 0..<4 { p[i*4+k] = 0 } }
  // 1) 두께가 9픽셀 넘는 덩어리(가로·세로 모두)만 몸으로 보고, 몸에서 8픽셀 넘게 떨어진 것은 전부 지움
  let R = 4; var sum = [Int](repeating: 0, count: (W+1)*(H+1))
  for y in 0..<H { for x in 0..<W { sum[(y+1)*(W+1)+x+1] = (A(x,y) > 128 ? 1 : 0) + sum[y*(W+1)+x+1] + sum[(y+1)*(W+1)+x] - sum[y*(W+1)+x] } }
  var core = [Int](repeating: 0, count: (W+1)*(H+1))
  func box(_ s: [Int], _ x:Int,_ y:Int,_ r:Int)->Int { let a=max(0,x-r),b=min(W,x+r+1),t=max(0,y-r),d=min(H,y+r+1); return s[d*(W+1)+b]-s[t*(W+1)+b]-s[d*(W+1)+a]+s[t*(W+1)+a] }
  for y in 0..<H { for x in 0..<W { core[(y+1)*(W+1)+x+1] = (box(sum,x,y,R) == (2*R+1)*(2*R+1) ? 1 : 0) + core[y*(W+1)+x+1] + core[(y+1)*(W+1)+x] - core[y*(W+1)+x] } }
  // 카운터 윗선보다 아래(소매 윤곽선만 남은 곳)는 몸통 가로 폭 안이면 지우지 않음. 폭 = 윗선 14픽셀 위에서 잰 값
  var lo = W, hi = 0; for y in (L-40)...(L-14) { for x in 0..<W where box(core,x,y,R) > 0 { lo = min(lo,x); hi = max(hi,x) } }
  var n1 = 0
  for y in (L-12)..<H { for x in 0..<W where A(x,y) > 0 && box(core,x,y,8) == 0 && (x < lo-1 || x > hi+1 || y > H-14) { clear(y*W+x); n1 += 1 } }
  // 2) 흰 틈: 거의 순백이고 카운터 윗선 위에서 끝나는 작은 덩어리 (가운데 셔츠·그릇·소맷단은 제외)
  var seen = [Bool](repeating: false, count: W*H), n2 = 0
  func white(_ i: Int) -> Bool { p[i*4+3] > 250 && min(p[i*4], p[i*4+1], p[i*4+2]) >= 244 }
  func pale(_ i: Int) -> Bool { p[i*4+3] > 200 && min(p[i*4], p[i*4+1], p[i*4+2]) >= 222 }
  for y in (L-150)..<(L+2) { for x in 0..<W { let s = y*W+x; if seen[s] || !white(s) { continue }
    var q = [s], m = [Int](), x0=x,x1=x,y0=y,y1=y; seen[s] = true
    while let i = q.popLast() { m.append(i); let u=i%W,v=i/W; x0=min(x0,u);x1=max(x1,u);y0=min(y0,v);y1=max(y1,v)
      for (a,b) in [(u-1,v),(u+1,v),(u,v-1),(u,v+1)] where a>=0&&a<W&&b>=0&&b<H { let j=b*W+a; if !seen[j] && pale(j) { seen[j]=true; q.append(j) } } }
    let cx = Double(x0+x1)/2/Double(W)
    if ProcessInfo.processInfo.environment["NOGAP"] == nil && m.count > 60 && m.count < 6000 && y1 <= L+3 && y1 > L-70 && y1-y0 > x1-x0 && (cx < 0.42 || cx > 0.58) {
      n2 += m.count; let set = Set(m)
      for i in m { clear(i) }
      for i in m { for j in [i-1,i+1,i-W,i+W] where !set.contains(j) && p[j*4+3] > 0 { let w = Double(min(p[j*4],p[j*4+1],p[j*4+2]))/255; if w > 0.25 { for k in 0..<3 { p[j*4+k] = UInt8(max(0, Double(p[j*4+k]) - 255*w)) }; p[j*4+3] = UInt8(255*(1-w)) } } }
    } } }
  // 3) 바깥과 이어지지 않은 빈 곳 (윤곽선의 작은 틈은 2픽셀까지 막힌 것으로 봄)
  var wall = [Bool](repeating: false, count: W*H); for y in 0..<H { for x in 0..<W where A(x,y) > 60 { for dy in -2...2 { for dx in -2...2 { let a=x+dx,b=y+dy; if a>=0&&a<W&&b>=0&&b<H { wall[b*W+a] = true } } } } }
  var out = [Bool](repeating: false, count: W*H), q = [Int]()
  for x in 0..<W { for y in [0,H-1] where !wall[y*W+x] { out[y*W+x]=true; q.append(y*W+x) } }; for y in 0..<H { for x in [0,W-1] where !wall[y*W+x] && !out[y*W+x] { out[y*W+x]=true; q.append(y*W+x) } }
  while let i = q.popLast() { let u=i%W,v=i/W; for (a,b) in [(u-1,v),(u+1,v),(u,v-1),(u,v+1)] where a>=0&&a<W&&b>=0&&b<H { let j=b*W+a; if !out[j] && !wall[j] { out[j]=true; q.append(j) } } }
  var inside = [Bool](repeating: false, count: W*H), st = [Int]()
  for y in (L-12)..<H { for x in 0..<W { let i=y*W+x; if !wall[i] && !out[i] { inside[i]=true; st.append(i) } } }
  while let i = st.popLast() { let u=i%W,v=i/W; for (a,b) in [(u-1,v),(u+1,v),(u,v-1),(u,v+1)] where a>=0&&a<W&&b>=L-14&&b<H { let j=b*W+a; if !inside[j] && !out[j] && wall[j] && A(a,b) < 200 { // 막힌 테두리 안쪽까지 넓힘 (바깥에 가까우면 멈춤)
      var near = false; for dy in -2...2 { for dx in -2...2 { let e=a+dx,g=b+dy; if e>=0&&e<W&&g>=0&&g<H&&out[g*W+e] { near = true } } }; if !near { inside[j]=true; st.append(j) } } } }
  var n3 = 0
  let fill = ProcessInfo.processInfo.environment["FILL"] != nil // 소매가 비어 있는 그림만 (토쿠·요시에)
  if fill { for x in 0..<W { var col: (Double,Double,Double)? = nil
    for y in (L-30)..<H { let i=y*W+x; let l = Int(p[i*4])+Int(p[i*4+1])+Int(p[i*4+2])
      if y < L-7 && p[i*4+3] > 250 && l > 150 { col = (Double(p[i*4]),Double(p[i*4+1]),Double(p[i*4+2])) }
      let sr = Int(p[i*4]), sg = Int(p[i*4+1]), sb = Int(p[i*4+2]); if y >= L-30 && sr > 185 && sg > 125 && sg - sb > 15 { col = nil; if y >= L-7 { break } } // 손을 만나면 멈춤
      if y >= L-7, inside[i], let k = col { let a = Double(p[i*4+3])/255; p[i*4]=UInt8(min(255,Double(p[i*4])+k.0*(1-a))); p[i*4+1]=UInt8(min(255,Double(p[i*4+1])+k.1*(1-a))); p[i*4+2]=UInt8(min(255,Double(p[i*4+2])+k.2*(1-a))); p[i*4+3]=255; n3 += 1 } } } }
  // 4) 팔꿈치와 몸 사이에 남은 탁자 선: 카운터 윗선 높이에서 위아래가 빈 얇은 가로줄이 길게 이어질 때만
  var n4 = 0, al = (0..<W*H).map { Int(p[$0*4+3]) }
  func T(_ x:Int,_ y:Int)->Bool { let v = { (b:Int) in b<0||b>=H ? 0 : al[b*W+x] }; if v(y) <= 12 { return false }; var u=y,d=y; while u>y-9 && v(u-1)>12 { u-=1 }; while d<y+9 && v(d+1)>12 { d+=1 }; return d-u <= 5 }
  for y in (L-8)...(L+8) { let t = (0..<W).map { T($0,y) }; var x = 0
    while x < W { if !t[x] { x += 1; continue }; var e = x, gap = 0, k = x; while k < W && gap < 6 { if t[k] { e = k; gap = 0 } else { gap += 1 }; k += 1 }
      if e - x >= 18 { for u in x...e where t[u] { clear(y*W+u); n4 += 1 } }; x = e + 1 } }
  _ = al.count; al = []

  let o = CGImageDestinationCreateWithURL(URL(fileURLWithPath: f) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(o, c.makeImage()!, nil); CGImageDestinationFinalize(o); print(f, "선", n1, "흰 틈", n2, "채움", n3, "안쪽 선", n4)
}
