# Sculpt in a local frame, +Y up and -Z toward the face. No third-party geometry.
# 17..19 are deformable fish materials. 20..22 are velvet, tail and bark.
wild_rng=np.random.default_rng(809)
def rings(n,m):
 j=np.arange((m-1)*n);l=j+1-(j%n==n-1)*n
 return np.vstack([np.array([j,l,l+n]).T,np.array([j,l+n,j+n]).T])
def profile(stations,paint,n=28,k=20):
 # height, horizontal radius, depth, center in Z
 u=np.arange(n)*tau/n
 p=np.array([np.stack((w*np.sin(u),y+0*u,z-d*np.cos(u)),axis=-1) for y,w,d,z in stations])
 primitive(p,rings(n,len(p)),paint,k)
def cord(points,c,n=11,k=20,steps=4):
 # Radius-varying Catmull-Rom sweep with parallel-transport frames
 q=np.array([points[0]]+points+[points[-1]],float)
 t=np.linspace(0,1,steps,endpoint=False)[:,None]
 a,b,d,e=[q[i:len(q)-3+i,None,:] for i in range(4)]
 p=.5*((2*b)+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*(b-d)+e-a)*t*t*t)
 p=np.vstack([p.reshape(-1,4),q[-1]])
 N=normalize(np.gradient(p[:,:3],axis=0))
 U=np.eye(3)[np.argmin(abs(N[0]))]
 v=[];nn=[]
 h=tau*np.arange(n)[:,None]/n
 for o,z in zip(p,N):
  U=normalize(U-z*np.dot(z,U));V=np.cross(z,U)
  f=np.cos(h)*U+np.sin(h)*V
  v.append(o[:3]+f*max(.0005,o[3]));nn.append(f)
 cc=col(c) if isinstance(c,str) else np.repeat(c(np.linspace(0,1,len(p))),n,axis=0)
 primitive(v,rings(n,len(p)),cc,k,np.array(nn).reshape(-1,3))
def tuft(a,b,width,c,k=20):
 a=np.array(a);b=np.array(b);r=normalize(np.cross((b-a),[0,0,1]))*width
 m=a*.46+b*.54+[0,.004,-width*.7]
 primitive([a-r,a+r,m-r*.65,m+r*.65,b],[[0,1,2],[1,2,3],[2,3,4]],c,k)
def coat(o,r,c,n=22,m=14,k=20):sphere(o,r,c,n,m,k)
# Red-tailed guenon. The hands and feet wrap round a branch with radius .10.
key='guenon'
profile([(.075,.026,.026,.06),(.087,.139,.126,.059),(.147,.188,.19,.057),(.278,.174,.174,.031),(.38,.153,.153,.018),(.505,.173,.147,-.027),(.581,.161,.138,-.041),(.665,.105,.105,-.056),(.712,.012,.01,-.059)],'955537')
coat((0,.426,-.097),(.14,.242,.095),'edca8e')
coat((0,.504,-.106),(.128,.152,.095),'ffeac4')
for s in [-1,1]:
 # Bent thigh and planted heel
 cord([(s*.103,.19,.062,.076),(s*.157,.221,.031,.108),(s*.219,.31,-.076,.083),(s*.24,.28,-.107,.069),(s*.239,.153,-.042,.046),(s*.23,.121,-.016,.044)],'714330',16)
 coat((s*.235,.10,-.048),(.057,.032,.082),'392532',13,8)
 for f in range(4):
  x=s*(.192+f*.026)
  cord([(x,.11,-.061,.015),(x,.087,-.097,.014),(x,.04,-.113,.012),(x,.023,-.105,.005)],'352534',7,steps=2)
 # Long forearms taper from the shoulders to dark wrists.
 if s<0:
  cord([(s*.092,.567,-.01,.05),(s*.15,.519,-.053,.078),(s*.18,.367,-.097,.057),(s*.149,.246,-.076,.055),(s*.12,.131,-.06,.035)],lambda t:col('9c5835')+(col('3b2630')-col('9c5835'))*t[:,None],16)
  coat((s*.116,.112,-.059),(.046,.037,.052),'392637',14,8)
  for i in range(4):
   x=s*(.082+i*.022)
   cord([(x,.122,-.069,.013),(x,.088,-.102,.0125),(x,.046,-.119,.011),(x,.015+abs(i-1)*.009,-.11,.01),(x,.01+abs(i-1)*.009,-.095,.006)],'402834',8,steps=2)
 for j in range(19):
  a=wild_rng.random();x=s*(.12-.054*a)
  tuft((x,.569-.18*a,-.17),(x+s*.03,.49-.205*a,-.183),.016,['efcb93','d5995f','f7d9ac'][j%3])
key='guenonHead'
# crown, black cap, cream whiskers, shaded face mask and short muzzle
profile([(-.167,.03,.039,-.05),(-.143,.127,.153,-.027),(-.069,.216,.196,-.012),(.018,.238,.213,0),(.101,.224,.202,.021),(.175,.18,.157,.024),(.21,.122,.112,.031),(.231,.068,.057,.034),(.238,.002,.002,.035)],'814124',36)
for s in [-1,1]:
 coat((s*.233,.033,.013),(.082,.091,.044),'452530')
 coat((s*.242,.032,-.014),(.056,.066,.024),'cb7353',16,10,3)
 coat((s*.244,.033,-.029),(.038,.045,.014),'703739',14,8,3)
 coat((s*.175,-.038,-.091),(.091,.107,.094),'ffedc0')
 coat((s*.146,-.097,-.097),(.091,.073,.081),'e9bc83')
 for h in range(40):
  u=wild_rng.uniform(-1,1);z=-.184+.058*abs(u)**2
  tuft((s*.155,-.046+u*.094,z),(s*wild_rng.uniform(.235,.289)-abs(u)*.026,-.112+.092*u+wild_rng.uniform(-.023,.016),z+.055),.015,['ffedc0','fcebc7','fff5d8','e7c791'][h%4])
 coat((s*.155,.066,-.105),(.076,.071,.074),'38232a')
coat((0,-.007,-.14),(.181,.167,.108),'382533',32,20,3)
coat((0,-.076,-.214),(.11,.094,.075),'58404a',28,16,3)
coat((0,-.114,-.235),(.083,.048,.046),'775253',24,12,3)
for s in [-1,1]:
 coat((s*.071,.016,-.22),(.083,.079,.039),'201625',22,14,3)
 cord([(s*.008,.069,-.236,.013),(s*.044,.093,-.231,.02),(s*.099,.101,-.212,.021),(s*.144,.085,-.193,.013),(s*.194,.052,-.174,.001)],'bf874a',12)
 cord([(s*.029,.069,-.247,.001),(s*.086,.087,-.232,.009),(s*.136,.074,-.207,.008),(s*.155,.054,-.193,.001)],'ead397',9)
 # long eyebrow guard hairs
 for j in range(11):
  u=j*.01
  tuft((s*(.045+u),.095,-.228+.29*u),(s*(.087+u),.126+.009*sin(j),-.187+.21*u),.005,'db9e5c')
coat((0,-.041,-.259),(.055,.044,.041),'ffedd0',24,15)
coat((0,-.072,-.279),(.042,.018,.018),'ad7564',16,9,3)
for s in [-1,1]:
 coat((s*.023,-.074,-.293),(.012,.008,.006),'2a1521',12,7,3)
cord([(-.064,-.103,-.269,.002),(-.041,-.111,-.282,.005),(0,-.115,-.286,.005),(.039,-.11,-.282,.005),(.065,-.099,-.268,.001)],'20131a',8,3)
for j in range(130):
 a=wild_rng.uniform(-1.45,1.45);v=wild_rng.uniform(.57,1.52)
 x=.226*sin(a)*cos(v);y=.218*sin(v);z=-.2*cos(a)*cos(v)+.015
 tuft((x,y,z),(x+.024+.024*sin(a),y+wild_rng.uniform(.017,.052),z+.032),.009,['ac6036','874021','bc6e37','7c3c23'][j%4])
key='guenonEyes'
for s in [-1,1]:
 x=s*.076
 coat((x,0,-.244),(.051,.046,.034),'110e19',22,14,2)
 coat((x,0,-.258),(.044,.039,.025),'af5721',22,14,2)
 coat((x,.004,-.265),(.036,.034,.021),'28141a',18,12,2)
 coat((x,.005,-.269),(.028,.032,.02),'0e0b15',18,12,2)
 coat((x+.014,.023,-.288),(.009,.009,.006),'fffde9',10,7,2)
 coat((x-.016,-.014,-.286),(.005,.004,.003),'bdd8fc',8,6,2)
key='guenonTail'
cord([(0,.158,.16,.044),(-.221,.148,.191,.04),(-.351,.088,.186,.037),(-.402,-.07,.193,.037),(-.398,-.255,.067,.034),(-.318,-.435,-.076,.032),(-.199,-.58,-.12,.031),(-.201,-.724,-.109,.029),(-.316,-.805,-.137,.027),(-.426,-.765,-.15,.02),(-.441,-.717,-.157,.006)],lambda t:col('663226')+(col('e35521')-col('663226'))*np.minimum(1,t*3)[:,None],14,21)
key='bough'
cord([(-3,-.6,.54,.28),(-1.61,-.294,.26,.19),(-.72,-.108,.056,.143),(-.30,-.013,.007,.113),(0,0,0,.106),(.33,.004,0,.11),(.57,.041,.06,.089),(1.02,.179,.21,.054),(1.46,.58,.22,.005)],'704025',18,22)
cord([(-.72,-.126,.08,.107),(-.58,.158,.19,.074),(-.68,.46,.217,.051),(-.536,.768,.238,.018),(-.53,1,.27,.002)],'724530',12,22)
for a,b,z in [(-.61,.375,.19),(-.57,.72,.21),(.58,.1,.06),(.89,.16,.148),(-.71,-.047,-.06)]:
 for j in range(8):
  leaf((a,b,z),tau*j/8,.22+wild_rng.random()*.32,.053+wild_rng.random()*.037,.37+wild_rng.random()*.26,.27+wild_rng.random()*.34,['5b942f','aac52f','397b25','136233'][j%4])
for j in range(47):
 x=wild_rng.uniform(-.96,.86)
 if abs(x)>.29:coat((x,.08+.147*x,.028),(.07,.024,.058),['597a20','749728','488026'][j%3],7,4,0)

# Congo tetra. Elliptical longitudinal sections taper to a narrow caudal peduncle.
key='tetra'
sec=np.array([[-.475,.004,.005,-.021],[-.456,.034,.038,-.013],[-.402,.066,.073,-.006],[-.325,.09,.108,-.001],[-.232,.103,.145,.003],[-.107,.101,.172,.012],[.01,.092,.173,.013],[.096,.079,.149,.011],[.177,.061,.118,.005],[.268,.038,.073,.005],[.342,.023,.044,.004],[.396,.012,.048,.004]])
n=36;u=np.arange(n)*tau/n
v=np.vstack([np.stack([w*np.cos(u),y+h*np.sin(u),z+u*0],axis=1) for z,w,h,y in sec])
palette=np.array([col(c) for c in ['eef6e4','d3ede4','94dee8','2099bc','f69c28','ffdd58','c27624','24979c','1f5370','153749']])
color=np.stack([np.interp(v[:,1],[-.17,-.098,-.06,-.014,.018,.039,.064,.081,.13,.19],x) for x in palette.T],axis=1)
primitive(v,rings(n,len(sec)),color,17)
for s in [-1,1]:
 for r,x,c in [(.047,.085,'17374b'),(.041,.090,'ffcf6a'),(.029,.099,'081328'),(.009,.111,'ffffff')]:
  coat((s*x,.026+(.011 if r<.01 else 0),-.331-(.014 if r<.01 else 0)),(.012 if r>.01 else .005,r,r),c,13,9,19)
 cord([(s*.078,.084,-.282,.001),(s*.097,.03,-.249,.006),(s*.095,-.046,-.256,.004),(s*.067,-.082,-.275,.001)],'12456a',6,19)
 cord([(s*.003,-.023,-.476,.003),(s*.036,-.028,-.453,.003),(s*.058,-.018,-.414,.001)],'1a3c48',6,19)
# Membranes built ray by ray with a luminous hem, recessed webs and tinted spines.
def fan(root,tips,tints):
 points=[];colors=[];faces=[]
 for i,tip in enumerate(tips):
  a=i/(len(tips)-1)
  for j,w in enumerate([0,.26,.55,.8,.935,1]):
   p=(1-w)*np.array(root(a))+w*np.array(tip)
   p[2]-=.022*sin(pi*w);p[0]+=.006*sin(pi*w)*sin(i*1.8)
   points.append(p);colors.append(col(tints[j])*(1 if i%2 or j==5 else .72))
   k=len(points)-1
   if i*j:faces.extend([[k-7,k-6,k],[k-7,k,k-1]])
 primitive(points,faces,colors,18)
def fin(root,outline,c):
 p=np.array(outline)
 t=np.linspace(0,len(p)-1,(len(p)-1)*4+1)
 fan(root,np.stack([np.interp(t,np.arange(len(p)),x) for x in p.T],axis=1),c.split())
ice='176080 609bbb a0d6d9 778bb8 426099 e6ffff'
rose='c55818 f89521 e7b058 b3d9e4 566ba2 e4ffff'
fin(lambda u:(0,.049-.091*u,.326+.021*sin(pi*u)),[(0,.18,.607),(0,.112,.581),(0,.053,.526),(0,.027,.621),(0,.003,.671),(0,-.022,.611),(0,-.055,.529),(0,-.117,.583),(0,-.161,.601)],rose)
fin(lambda u:(0,.16-u*.069,-.064+.252*u),[(0,.271,.046),(0,.287,.11),(0,.256,.205),(0,.222,.316),(0,.174,.217),(0,.118,.197)],ice)
fin(lambda u:(0,-.151+u*.105,.021+.274*u),[(0,-.233,.114),(0,-.221,.192),(0,-.176,.272),(0,-.095,.302)],ice)
for s in (-1,1):
 fin(lambda u:(s*.082,-.021-.038*u,-.211+.034*u),[(s*.183,-.045,-.029),(s*.185,-.091,-.054),(s*.132,-.115,-.098)],rose)
 fin(lambda u:(s*.042,-.134,-.146+.07*u),[(s*.086,-.22,-.016),(s*.073,-.209,.017),(s*.062,-.164,-.013)],rose)
# Riverbed tussocks, pebble bed and cover for the chest
key='eelgrass'
for i in range(25):
 a=i*2.4;x=.22*cos(a);z=.22*sin(a);w=wild_rng.uniform(.025,.07)
 h=wild_rng.uniform(.45,1.59);u=np.linspace(0,1,12)
 ribbon=np.stack([x*(1+u*1.9)+.12*np.sin(6*u+a)*u,u*h,z*(1+u)],axis=1)
 off=np.sin(u*pi)**.56*w
 strip(ribbon-np.stack([off,off*.21,off*.4],axis=1),ribbon+np.stack([off,off*.2,off*.4],axis=1),['177670','2f9957','73b639','b5b841'][i%4],23)
key='gravel'
box((0,.44,0),(6,.49,6),'8d8067')
for i in range(226):
 x,z=wild_rng.uniform(-4.85,3,2);w=wild_rng.uniform(.035,.271)
 coat((x,.914,z),(w,w*.48,w*.88),['34464a','786857','7f8271','bba583','4a6060'][i%5],8,5,0)
# Shoulder and elbow segments are posed from endpoints by a two-link solver.
key='guenonUpper'
cord([(0,-.039,0,.02),(0,0,0,.072),(0,.07,0,.071),(0,.16,0,.058),(0,.224,0,.053),(0,.253,0,.03)],'884629',16)
key='forearm'
cord([(0,-.041,0,.018),(0,-.022,0,.046),(0,.02,0,.057),(0,.105,0,.051),(0,.222,0,.034),(0,.252,0,.015)],lambda u:col('663728')+(col('382234')-col('663728'))*u[:,None],16)
key='paw'
coat((0,.004,.008),(.047,.042,.054),'432733',14,10)
for j in range(4):
 x=(j-1.5)*.021
 cord([(x,.006,.001,.012),(x,.013,-.036,.013),(x,.047,-.061,.011),(x-.005,.068-.009*abs(j-1),-.061,.009),(x-.006,.076-.009*abs(j-1),-.053,.006)],'38232c',8)
cord([(.029,.003,.023,.016),(.054,.048,.023,.013),(.049,.075,.011,.009),(.04,.081,.01,.005)],'34212e',9)
key='fig'
coat((0,.069,0),(.059,.055,.056),'ed3f19',20,12,3)
cord([(0,.111,0,.004),(.003,.132,0,.004),(.014,.149,.003,.002)],'733f16',6,0)
leaf((.001,.12,.0),1.44,.088,.024,.056,.084,'89be2e',8)
key='riverPlant'
for j in range(13):
 a=2.4*j;h=.3+wild_rng.random()*.63
 path=[(0,0,0,.011),(.15*cos(a),h*.5,.15*sin(a),.009),(.23*cos(a),h,.23*sin(a),.003)]
 cord(path,'577d40',5,23)
 for k in range(3):
  leaf((.23*cos(a),h,.23*sin(a)),a+k*2.1,.13+.17*wild_rng.random(),.055,.19,.123,['94b544','208365','589f41'][k],5)
# Ribbed leaves for the close lens. Build a folded blade with its midrib and veins.
key='foliage'
for j,(angle,length,width,bend) in enumerate([(-.98,.64,.09,.29),(-.57,.51,.11,.22),(-.24,.81,.118,.175),(.21,.46,.085,.124),(.98,.41,.087,.17)]):
 X=np.array([cos(angle),sin(angle),0]);Y=np.array([-sin(angle),cos(angle),0])
 def blade(u,v):
  w=width*v*np.maximum(.0001,np.sin(u*pi))**.74
  p=(X*length+np.array([0,0,-.047*j]))*u+Y*(bend*u*(1-u)*2+w)
  p[2]+=abs(w)*.38+.043*sin(4*u)+.012*v*sin(u*8)
  return p
 for side in [-1,1]:
  uv=[(u,v) for u in np.linspace(0,1,21) for v in np.linspace(0,side,5)]
  ix=[]
  for i in range(20):
   for h in range(4):
    a=i*5+h;ix.extend([[a,a+1,a+5],[a+5,a+6,a+1]])
  colors=[col(['245036','559633','416e23','71a333','24634c'][j])*(.67+.49*u+.16*abs(v)) for u,v in uv]
  primitive([blade(u,v) for u,v in uv],ix,colors,24)
  for u in np.arange(.1,.81,.105):
   path=[blade(u+.166*v,v*side)-[0,0,.001] for v in np.linspace(0,.91,6)]
   strip(path,[q+.002*X for q in path],'76a43b',24)
 mid=[blade(u,0)-[0,0,.002] for u in np.linspace(0,1,21)]
 strip(mid,[p+.005*Y for p in mid],'b1cb66',24)
key='snag'
cord([(-2.6,.12,.16,.24),(-1.67,.28,0,.31),(-.76,1.04,.021,.19),(.039,1.49,.08,.088),(.73,1.56,-.13,.013)],'302922',11,22)
cord([(-.97,.84,.026,.148),(-.34,.98,-.24,.089),(.1,.79,-.15,.048),(.39,.89,-.17,.007)],'423022',8,22)
