import Foundation
import CoreGraphics
import ImageIO
import CoreText

// Original artwork for the CongoLingo Practice game boxes, drawn at 4x.
// Run on macOS with a built Loba.app (for Fredoka.ttf and drc-map.json) and an output folder.
// Copy the identical PNGs to Loba/Resources and Android's res/drawable-nodpi.
guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: swift Tools/PracticeArt.swift <Loba.app> <output directory>")
}
typealias G = CGFloat
typealias P = CGPoint
let rgb = CGColorSpace(name:CGColorSpace.sRGB)!
let root = URL(fileURLWithPath:CommandLine.arguments[1])
let out = URL(fileURLWithPath:CommandLine.arguments[2])
let fontFile = root.appendingPathComponent("Fredoka.ttf")
CTFontManagerRegisterFontsForURL(fontFile as CFURL, .process, nil)
let ctx = CGContext(data:nil,width:640,height:352,bitsPerComponent:8,bytesPerRow:0,space:rgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
let night = 0x241541, white = 0xffffff, butter = 0xfff2bd
ctx.translateBy(x:0,y:352);ctx.scaleBy(x:4,y:-4)
ctx.setLineJoin(.round);ctx.setLineCap(.round)
func col(_ n:Int,_ a:G=1)->CGColor {CGColor(colorSpace:rgb,components:[G(n>>16)/255,G((n>>8)&255)/255,G(n&255)/255,a])!}
func at(_ x:G,_ y:G,_ angle:G=0,_ scale:G=1,_ draw:()->Void){
    ctx.saveGState();ctx.translateBy(x:x,y:y);ctx.rotate(by:angle * .pi/180);ctx.scaleBy(x:scale,y:scale);draw();ctx.restoreGState()
}
func color(_ p:CGPath, _ n:Int, _ a:G=1){
    ctx.setFillColor(col(n,a));ctx.addPath(p);ctx.fillPath()
}
func shade(_ p:CGPath, _ shades:[Int],_ dir:G=0){
    ctx.saveGState();ctx.addPath(p);ctx.clip()
    let b=p.boundingBoxOfPath
    let g=CGGradient(colorsSpace:rgb,colors:shades.map{col($0)} as CFArray,locations:nil)!
    ctx.drawLinearGradient(g,start:P(x:b.midX-b.width*dir/2,y:b.minY),end:P(x:b.midX+b.width*dir/2,y:b.maxY),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation]);ctx.restoreGState()
}
func edge(_ p:CGPath,_ n:Int,_ w:G,_ a:G=1){
    ctx.setStrokeColor(col(n,a));ctx.setLineWidth(w);ctx.addPath(p);ctx.strokePath()
}
func pill(_ x:G,_ y:G,_ w:G,_ h:G,_ r:G)->CGPath{
    CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil)
}
func oval(_ x:G,_ y:G,_ r:G,_ h:G?=nil)->CGPath{
    CGPath(ellipseIn:CGRect(x:x-r,y:y-(h ?? r),width:r*2,height:2*(h ?? r)),transform:nil)
}
func path(_ a:[G],_ close:Bool=true)->CGPath{
    let p=CGMutablePath();p.move(to:P(x:a[0],y:a[1]))
    for i in stride(from:2,to:a.count,by:2){p.addLine(to:P(x:a[i],y:a[i+1]))}
    if close {p.closeSubpath()};return p
}
func shadow(_ x:G,_ y:G,_ r:G,_ h:G,_ a:G=0.14) {
    at(x,y) {
        ctx.scaleBy(x:r,y:h)
        let g=CGGradient(colorsSpace:rgb,colors:[col(night,a),col(night,a*0.72),col(night,0)] as CFArray,locations:nil)!
        ctx.drawRadialGradient(g,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:1,options:[])
    }
}
func type(_ s:String,_ x:G,_ y:G,_ size:G,_ n:Int) {
    let descriptor=CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute:"Fredoka",kCTFontVariationAttribute:[2003265652:690]] as CFDictionary)
    let font = CTFontCreateWithFontDescriptor(descriptor,size,nil)
    let line = CTLineCreateWithAttributedString(NSAttributedString(string:s,attributes:[
        NSAttributedString.Key(kCTFontAttributeName as String):font, NSAttributedString.Key(kCTForegroundColorAttributeName as String):col(n)]))
    at(x,y) {
        ctx.textMatrix = .identity;ctx.scaleBy(x:1,y:-1)
        let b=CTLineGetBoundsWithOptions(line,.useGlyphPathBounds)
        ctx.textPosition = P(x:-b.midX,y:-b.midY); CTLineDraw(line,ctx)
    }
}
func stars(_ x:G, _ y:G,_ r:G,_ n:Int=white) {
    at(x,y,0,r){color(path([-1,0,-0.25,-0.25,0,-1.2,0.25,-0.25,1,0,0.25,0.25,0,1.2,-0.25,0.25]),n)}
}
func sprig(_ x:G,_ y:G,_ angle:G,_ w:G,_ tint:Int) {
    at(x,y,angle,w){
        let p = CGMutablePath()
        p.move(to:.zero);p.addCurve(to:P(x:0,y:-27),control1:P(x:-5,y:-8),control2:P(x:-7,y:-18))
        p.addCurve(to:.zero,control1:P(x:7,y:-18),control2:P(x:6,y:-7))
        color(p,tint);color(path([0,0,-1.7,-9,0,-24]),white,0.24)
    }
}
func rays(_ x:G,_ y:G,_ a:G,_ n:Int) {
    at(x,y,a){for d:G in [-38,0,38]{at(0,0,d) {color(pill(-1.6,-14,3.2,d==0 ? 9:6,1.6),n)}}}
}
func block(_ x:G,_ y:G,_ angle:G,_ size:G,_ c:[Int],_ text:String,_ ink:Int=white) {
    at(x,y,angle,size/36) {
        let shape = pill(-18,-18,36,36,7)
        at(0,4){color(shape,c[2])}
        shade(shape,[c[0],c[1]],0.6);edge(pill(-17,-17,34,34,6.4),white,1.7,0.32)
        type(text,0,1.55,31,c[2]);type(text,0,0,31,ink)
    }
}
func render(_ name:String,_ draw:()->Void) {
    ctx.clear(CGRect(x:0,y:0,width:160,height:88));at(0,0){draw()}
    let url=out.appendingPathComponent("practice_"+name+".png")
    let dest=CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(dest,ctx.makeImage()!,nil);precondition(CGImageDestinationFinalize(dest))
}
func leafPair(_ x:G,_ y:G,_ sign:G) {
    at(x,y) {
        ctx.scaleBy(x:sign,y:1)
        sprig(0,0,-26,0.96,0x21a288);sprig(0,1,-61,0.84,0x56c061);sprig(0,1,-91,0.55,0x198b74)
    }
}
let paper = [0xfffefa,0xffeba0,0xca7922]
let blue = [0x54dfff,0x2382ed,0x214bb9], pink = [0xff9980,0xf34852,0xba2357], green = [0x68eab5,0x11af88,0x0b7173]
let honey = [0xffed72,0xffae22,0xda6518],purple = [0xc99bff,0x8447df,0x53279c]
render("hunt") {
    shadow(80,76,65,8);leafPair(41,64,1);leafPair(114,54,-1)
    at(78,45,-9) {
        let board=pill(-51,-22,102,44,10)
        at(0,5){color(board,0x573634)}; shade(board,[0x995736,0x733927]);edge(board,0x6d3224,1.6)
        for (i,s) in ["M","A","I"].enumerated() {block(G(i*32-32),-1,0,29.5,paper,s,0x532e3b)}
    }
    at(109,40,-36) {
        shadow(0,5,30,28)
        color(pill(-4,14,8,26,3),0x412e59)
        color(pill(-6,26,12,23,5),0x92273b)
        shade(pill(-6,25,11,22,5),[0xff8460,0xe7323d],1.3)
        color(pill(-6,25,12,4,1),0xffbc4b)
        color(pill(-4,31,2,11,1),0xffba91)
        color(oval(0,2,22),night)
        shade(oval(0,0,22),[0x68579a,0x291b55],0.4)
        shade(oval(0,0,18),[0xffffff,0x9ce7ff],0.6)
        edge(oval(0,0,18.5),0xffcb40,1.9)
        at(0,0,27){type("I",0,0,36,0x243d74)}
        color(oval(10,-7,2.8,5.0),white,0.84)
    }
    rays(32,27,-37,0x078675);stars(133,14,4)
}
render("numbers"){
    shadow(80,76,60,9)
    sprig(47,67,-51,1.2,0xff915b);sprig(48,68,-80,0.81,0xffbd41)
    sprig(113,64,55,1.11,0xff8d72);sprig(112,64,80,0.9,0xf65453)
    block(57,55,-8,38,blue,"1");block(101,55,9,39,pink,"3")
    block(80,23,6,36,honey,"2")
    rays(52,21,-48,0xde5733);stars(116,18,5);stars(129,32,2.6,0xe5523e)
}
render("guess"){
    shadow(81,76,57,8)
    func balloon(_ colors:[Int],_ s:String,_ dir:G){
        for h:G in [4,0] {
            at(0,h){
                ctx.scaleBy(x:dir,y:1)
                let box=pill(-31,-25,62,48,17)
                color(path([-19,16,-20,31,-5,20]),h==0 ? colors[1]:colors[2])
                if h>0 {color(box,colors[2])} else {shade(box,[colors[0],colors[1]],0.7);edge(pill(-30,-24,60,46,16),white,1.6,0.26)}
            }
        }
        color(pill(-20,-21,14,3,1.5),white,0.45)
        type(s,0,1.3,43,colors[2]);type(s,0,-1,43,white)
    }
    at(103,34,12,0.88){balloon(honey,"!",-1)}
    at(57,39,-10){balloon(purple,"?",1)}
    stars(19,22,5);rays(129,55,110,0xae49a5)
}
render("map"){
    let catalog=try! JSONSerialization.jsonObject(with:Data(contentsOf:root.appendingPathComponent("drc-map.json"))) as! [String:Any]
    let regions=catalog["regions"] as! [[String:Any]]
    let pieces=(catalog["provinces"] as! [[String:Any]]).map{ area -> (CGPath,Int) in
        let index=regions.firstIndex{($0["provinces"] as! [String]).contains(area["id"] as! String)}!
        let p=CGMutablePath()
        for line in (area["d"] as! String).split(separator:"M") {
            for (i,pt) in line.split(separator:"L").enumerated(){
                let xy=pt.split(separator:",").compactMap{Double($0.trimmingCharacters(in:.letters))}
                if xy.count==2{
                    let z=P(x:(xy[0]-320)*0.142,y:(xy[1]-330)*0.114)
                    if i==0 {p.move(to:z)} else {p.addLine(to:z)}
                }
            }
            p.closeSubpath()
        }
        return (p,[0x27bdb6,0x74ce65,0xb4db49,0x48c87c,0xffc14c,0xff9055,0xb595ff][index%7])
    }
    shadow(80,76,65,8)
    at(77,43,-9){
        for (p,_) in pieces {at(0,5){edge(p,0x236b93,4);color(p,0x236b93)}}
        for (p,_) in pieces {edge(p,0xfff9da,4.2);color(p,0xfff9da)}
        for (p,tint) in pieces {color(p,tint);edge(p,0xfffae0,0.7)}
    }
    at(99,45,10){
        shadow(0,1,14,4,0.33)
        let pin=CGMutablePath()
        pin.move(to:.zero);pin.addCurve(to:P(x:-16,y:-23),control1:P(x:-3,y:-4),control2:P(x:-16,y:-14))
        pin.addArc(center:P(x:0,y:-23),radius:16,startAngle:.pi,endAngle:2 * .pi,clockwise:false)
        pin.addCurve(to:.zero,control1:P(x:16,y:-14),control2:P(x:3,y:-4))
        at(0,2){color(pin,0x9f2547)};shade(pin,[0xff9864,0xff4141,0xd31853],0.55)
        color(oval(0,-23,7.8),0xb72043);color(oval(0,-22,6.6),0xfffcda)
        color(oval(-8,-32,3,1.7),white,0.57)
    }
    leafPair(34,65,1);leafPair(122,63,-1);stars(40,20,5);stars(133,23,3)
}
func disc(_ x:G,_ y:G,_ radius:G){
    at(x,y,-30,radius/35){
        color(oval(0,3,35),night);shade(oval(0,0,35),[0x221738,0x655481,0x1e133a,0x58456f,0x221538])
        for i in 0..<7 {edge(oval(0,0,G(33-i*3)),0xdbc3f5,0.54,0.41)}
        color(oval(0,0,13),0xffc548);shade(oval(0,0,11),pink);color(oval(0,0,3),night)
    }
}
render("radio"){
    shadow(81,76,56,7)
    at(81,45,-5){
        color(pill(-53,-30,106,60,12),0x71353e)
        shade(pill(-53,-32,106,57,12),[0xffec69,0xffa020])
        edge(pill(-51,-30,102,53,10),butter,1.7)
        disc(-15,-5,32)
        color(pill(23,-26,19,42,8),0xe7841d)
        edge(path([32,-15,32,2,16,14],false),night,4)
        edge(path([31,-15,31,1,15,13],false),white,2)
        color(oval(32,-16,7),night);color(oval(32,-17,4),0xff6047)
        color(pill(10,10,11,7,2),night)
    }
    rays(22,29,-42,0xb56627);stars(141,53,4)
}
render("call"){
    shadow(80,75,42,8)
    at(83,43,18) {
        color(pill(-4,9,8,20,3),night);color(pill(-18,26,36,7,3),night)
        let bow=CGMutablePath();bow.move(to:P(x:-24,y:-12));bow.addLine(to:P(x:-24,y:-5))
        bow.addArc(center:P(x:0,y:-5),radius:24,startAngle:.pi,endAngle:0,clockwise:true);bow.addLine(to:P(x:24,y:-12))
        edge(bow,night,5)
        shade(pill(-17,-37,34,50,17),[0xffeb91,0xffb734,0xf7832f],0.45)
        for i in 0...3 {
            for dir:G in [-1,1]{
                color(pill(dir == -1 ? -15 : 4,G(i*7-25),11,3.5,2),0x712a4a)
            }
        }
        color(oval(0,3,5),0xfff6c2);color(oval(0,3,3),0xf44e43)
    }
    for i in 0..<5 {
        let h:G=[6,15,24,12,6][i]
        for sign:G in [-1,1] {color(pill(78+sign*G(38+i*6),40-h/2,4,h,2),0x14696a,0.82)}
    }
}
render("listen"){
    shadow(80,75,47,9)
    at(80,47,9){
        let arch=CGMutablePath();arch.addArc(center:.zero,radius:36,startAngle:.pi,endAngle:2 * .pi,clockwise:false)
        edge(arch,night,12);at(0,-3){edge(arch,0x864bdd,9)};at(0,-6){edge(arch,0xcd9eff,3)}
        for side:G in [-1,1] {
            at(side*34,7,-12*side){
                ctx.scaleBy(x:side,y:1)
                color(pill(-4,-19,9,29,4),night);shade(pill(-4,-12,18,32,8),purple)
                shade(pill(-12,-16,17,39,8),[0x59427d,0x221535]);color(pill(2,-14,4,34,2),0xffba24)
            }
        }
        at(0,0,-20){color(oval(-4,9,7,5.6),0x7738ba);color(pill(-1,-10,4,19,2),0x7738ba);color(pill(-1,-10,13,6,2),0x7738ba)}
    }
    rays(36,18,-54,0x7655bc);stars(136,41,5)
}
render("books"){
    shadow(80,73,64,10)
    for sign:G in [-1,1] {
        at(80,72){
            ctx.scaleBy(x:sign,y:1)
            for i in 0...3 {
                at(0,G(-i)*2){
                    let page=CGMutablePath()
                    page.move(to:.zero);page.addQuadCurve(to:P(x:52,y:-6),control:P(x:23,y:-11))
                    page.addLine(to:P(x:46,y:-45))
                    page.addQuadCurve(to:P(x:0,y:-37),control:P(x:16,y:-53));page.closeSubpath()
                    if i==0 {edge(page,0x164ea1,7);color(page,0x207fdc)}
                    else {shade(page,[0xfffcea,0xffecb0],0.6);edge(page,0xeebb76,1)}
                }
            }
        }
    }
    let p=(0..<10).flatMap{(i:Int)->[G] in
        let a=G(i) * .pi/5,r:G=i%2==0 ? 19:9
        return [80+sin(a)*r,26-cos(a)*r]
    }
    let shape=path(p);edge(shape,0xf68a1e,4);shade(shape,[0xffef54,0xffb80d])
    rays(52,18,-40,0xe36433);rays(109,16,40,0xe36433)
}
render("review"){
    shadow(80,77,51,8)
    for i in 0...2 {
        at(G(61+i*18),i==2 ? 46:41,G(i*18-20)){
            let b=pill(-25,-30,50,60,9)
            at(0,4){color(b,[0x3a2676,0x953637,0xc08a45][i])}
            shade(b,[[0xb98cff,0x713ae7],[0xffad60,0xf44e41],[0xffffff,0xffecb6]][i])
            edge(pill(-23,-28,46,56,7),white,1.5,0.5)
            if i==2 {
                shade(oval(0,0,17),green)
                edge(path([-8,0,-2,7,9,-6],false),white,5)
            }
        }
    }
    stars(25,17,5)
}
render("phrase"){
    shadow(80,76,50,8)
    at(76,41,-10){
        color(pill(-32,-32,64,68,9),0x352376);color(pill(-31,-30,62,64,8),0xffefc6)
        shade(pill(-32,-34,64,63,8),[0x69c9ff,0x3472ed],0.7)
        color(pill(-24,-34,4,63,2),0x235bba)
        color(pill(-11,-20,33,20,4),0xfff4d6)
        for j:G in [-14,-8] {color(pill(-6,j,23,3,1.5),0xa56757,0.59)}
        color(path([6,30,6,43,12,39,18,43,18,30]),0xf74546)
    }
    at(113,43,26){
        color(path([-7,17,0,34,7,17]),0xffdda2);color(path([-3,27,0,34,3,27]),night)
        shade(pill(-7,-31,14,18,5),pink);color(pill(-7,-23,14,40,1),0xff9f18);color(pill(-6,-21,6,38,1),0xffdc39)
        color(pill(-7,-23,14,5,1),0xffefc7)
    }
    stars(33,39,5)
}

// Rewards and shop items use the same scale as the practice illustrations.
func gem(_ x:G, _ y:G, _ s:G, _ a:G) {
    at(x,y,a,s) {
        let body = path([-25,-4,-14,-16,14,-16,25,-4,0,20])
        shade(body,[0x98faff,0x1287fc,0x3640ae],0.6)
        color(path([-25,-4,-12,-4,0,20]),0x6577fd)
        color(path([25,-4,12,-4,0,20]),0x344ac7)
        color(path([-12,-4,0,-16,12,-4]),0xacfbff)
        color(path([-25,-4,-14,-16,-12,-4]),white,0.7)
        color(path([25,-4,14,-16,12,-4]),0x4bbcff)
        edge(path([-25,-4,25,-4],false),white,1.3,0.78)
        edge(body,white,0.9,0.65)
        stars(-10,-6,5)
    }
}

func medal(_ x:G,_ y:G,_ size:G){
    at(x,y,0,size) {
        let star=CGMutablePath()
        for i in 0..<10 {
            let a = G(i) * .pi / 5, r:G = i%2 == 0 ? 12:6.4
            let v=P(x:sin(a)*r,y:-cos(a)*r)
            if i == 0 {star.move(to:v)} else {star.addLine(to:v)}
        }
        star.closeSubpath()
        at(0,2){edge(star,0xd66210,3);color(star,0xd66210)}
        edge(star,butter,2);shade(star,[white,0xffed84])
    }
}
render("cup"){
    shadow(79,79,55,8)
    leafPair(51,72,1);leafPair(109,72,-1)
    at(80,42,-6){
        for s:G in [-1,1] {
            at(0,0) {
                ctx.scaleBy(x:s,y:1)
                let handle = CGMutablePath()
                handle.move(to:P(x:19,y:-22))
                handle.addCurve(to:P(x:14,y:2), control1:P(x:50,y:-33),control2:P(x:38,y:3))
                edge(handle,0xd36016,8);at(0,-1.2){edge(handle,0xffc739,6)}
                at(0,-2.5){edge(handle,0xfff2a9,1.8)}
            }
        }
        shade(pill(-6,2,12,24,4),[0xdb5a16,0xffda41,0xff9a18])
        shade(pill(-14,18,28,9,4),honey)
        shade(pill(-22,23,44,13,4),[0x774bbd,0x381765]);color(pill(-13,26,26,6,1),0xffcf39)
        let cup=CGMutablePath();cup.move(to:P(x:-24,y:-30));cup.addLine(to:P(x:24,y:-30))
        cup.addCurve(to:P(x:-24,y:-30),control1:P(x:24,y:26),control2:P(x:-24,y:26))
        shade(cup,[0xffcc36,0xffec73,0xffb217,0xf46b19],0.48)
        edge(cup,0xffed9a,1.5)
        shade(pill(-27,-33,54,8,4),[0xfff8af,0xffd342,0xe47b10])
        color(pill(-23,-32,30,2,1),white,0.85)
        medal(0,-10,0.91)
        stars(-20,-25,6);stars(19,-3,4)
    }
    for i:G in [-1,1] {
        stars(80+49*i,12,4,butter);stars(80+55*i,40,5)
        at(80+36*i,9,25*i){color(pill(-2,-5,4,10,1),0xf47d70)}
        at(80+59*i,22,-60*i){color(pill(-2,-5,4,10,1),0x69ffd5)}
    }
}
render("purse"){
    shadow(79,78,63,8)
    at(79,42,6) {
        shade(pill(-41,-24,82,56,12),[0xffc065,0xd05324,0xa63744])
        color(pill(-37,-20,75,39,6),0x582059)
        gem(10,-22,0.86,10);gem(-17,-18,0.78,-14)
        shade(pill(-42,-13,84,46,10),[0xffe869,0xffa51e,0xee601e],0.5)
        edge(pill(-40,-12,80,42,9),0xffef8f,1.5,0.8)
        color(pill(11,-3,34,22,8),0xa3324a);shade(pill(11,-5,34,21,8),[0xb683f4,0x6530bd])
        shade(oval(21,5,6),honey);stars(19,3,3)
        medal(-13,9,0.88)
    }
    gem(35,62,0.83,-15);gem(120,66,0.61,19)
    stars(29,25,5); stars(127,17,6,butter);stars(142,47,3)
}
render("refill"){
    shadow(80,76,47,8)
    at(77,46,-11) {
        let heart=CGMutablePath(); heart.move(to:P(x:0,y:-17))
        heart.addCurve(to:P(x:0,y:31),control1:P(x:25,y:-53),control2:P(x:66,y:-14))
        heart.addCurve(to:P(x:0,y:-17),control1:P(x:-66,y:-14),control2:P(x:-25,y:-53))
        at(0,4){color(heart,0xaf2448)}
        shade(heart,[0xff9672,0xff415a,0xea2255,0xbe2144],0.37)
        edge(heart,0xff776e,1.3)
        at(-18,-18,-30){color(oval(0,0,8,4),white,0.86)}
    }
    at(105,58) {
        color(oval(0,2,15),0x137c67);shade(oval(0,0,15),green)
        edge(oval(0,0,15),white,1.3);color(pill(-9,-3,18,6,2),white);color(pill(-3,-9,6,18,2),white)
    }
    rays(42,20,-39,0xea5155);stars(116,21,6)
}
render("ice"){
    shadow(80,76,49,9)
    at(80,41,10) {
        let ice = pill(-32,-30,64,63,13)
        at(0,5){color(ice,0x2b4bcd)}
        shade(ice,[0xb5ffff,0x47c9ff,0x5570ed],0.4)
        edge(pill(-30,-28,60,59,11),white,2,0.6)
        color(path([-27,-8,-8,-26,6,-26,-27,7]),white,0.32)
        for i in 0..<6 {
            at(0,0,G(i)*60) {
                edge(path([0,0,0,-21],false),white,4.4)
                edge(path([-6,-15,0,-10,6,-15],false),white,3.7)
            }
        }
    }
    stars(48,21,7);stars(114,54,7);stars(126,40,3)
}
render("boost"){
    shadow(80,78,51,8)
    for i in 0...2 {
        at(46+G(i*8),41+G(i*10),-18) {color(pill(-25,0,44,5,2.5),0xff9d27,0.96-G(i)*0.24)}
    }
    at(78,40,9) {
        let bolt=path([0,-31,25,-31,4,-4,25,-4,-14,36,-5,8,-26,8])
        at(0,4){edge(bolt,0xd36b14,4);color(bolt,0xd36b14)}
        edge(bolt,0xffb627,4);shade(bolt,[0xffffa9,0xffdb2e,0xff9416],0.62)
        edge(path([-18,2,2,-27,15,-27],false),white,2,0.78)
    }
    at(107,56,-10){color(pill(-22,-12,44,30,12),0x472180);shade(pill(-22,-15,44,30,12),purple);type("×2",0,0,22,white)}
    stars(45,21,6);stars(116,20,5)
}
