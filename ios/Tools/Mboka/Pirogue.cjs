// Small river ferry on the animated layer. 128 x 76 points.
const {createCanvas,Path2D}=require('@napi-rs/canvas')
const fs=require('node:fs'),path=require('node:path')
const cv=createCanvas(512,304),g=cv.getContext('2d')
g.scale(4,4)
g.lineCap=g.lineJoin='round'
function draw(d,c,stroke,w=1){
 const p=new Path2D(d)
 if(c){g.fillStyle=c;g.fill(p)}
 if(stroke){g.strokeStyle=stroke;g.lineWidth=w;g.stroke(p)}
}
function dot(x,y,r,c){g.beginPath();g.arc(x,y,r,0,Math.PI*2);g.fillStyle=c;g.fill()}
const wood='#602622',dark='#402033',yellow='#FFCE35',cream='#FFEEB9'
draw('M4 45 Q75 52 125 42 L104 59 L20 60Z',wood)
draw('M46 52 L46 5',null,dark,3.8);dot(46,5,3.2,yellow)
draw('M6 8 Q15 13 26 8 Q36 4 45 7 L45 32 Q36 29 26 33 Q16 37 6 33Z','#229BE6','#FAF6E5',1.7)
draw('M6 30 L39 6 L45 7 L45 13 L14 34 L6 33Z',yellow)
draw('M6 33 L43 7 L45 7 L45 11 L11 34Z','#F2382A')
let d=''
for(let i=0;i<10;i++){
 const a=i*Math.PI/5,r=i%2?2.5:6
 d+=(i?'L':'M')+(15+Math.sin(a)*r)+' '+(17-Math.cos(a)*r)
}
draw(d+'Z',yellow)
for(let j=0;j<3;j++){
 const x=60+j*13,y=43-5*(j%2)
 draw('M'+(x-7)+' '+(y+11)+' l0 -10 q0 -9 7 -9 q7 0 7 9 l0 10Z',j%2?'#008C66':yellow,wood,1.4)
 dot(x,y-15,6,'#833C29')
 draw('M'+(x-7)+' '+(y-17)+' q1 -9 12 -4 l4 5 h-16Z',j===1?'#F55626':cream)
}
draw('M5 44 Q73 57 124 41 Q112 62 98 67 L27 67 Q16 63 5 44Z','#D5511B',wood,3)
draw('M12 52 Q72 62 116 51 L110 57 Q64 68 16 58Z',yellow)
draw('M25 67 H99',null,wood,4)
draw('M87 40 L109 66',null,wood,4.2)
draw('M85 39 L107 66',null,'#FFC775',1.6)
fs.writeFileSync(path.join(process.argv[2]||'.','mboka_ferry.png'),cv.toBuffer('image/png'))
