// Capi Desvia — fases. Código puro (sem DOM): usado pelo jogo e pelo validador (validate.js).
(function(root){
const T=40,COLS=9,ROWS=15,W=COLS*T,H=ROWS*T,TAU=Math.PI*2;
const C=v=>(v+.5)*T;
function rng(seed){let a=seed>>>0;return()=>{a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
const LINE=(pts,speed,phase=0)=>({k:'line',pts:pts.map(p=>[C(p[0]),C(p[1])]),speed,phase});
const LOOP=(pts,speed,phase=0)=>({k:'loop',pts:pts.map(p=>[C(p[0]),C(p[1])]),speed,phase});
const ORB=(c,r,w,a)=>({k:'orb',cx:C(c[0]),cy:C(c[1]),r,w,a});
const STILL=c=>ORB(c,0,0,0);
const RING=(c,n,r0,r1,pw,w,po=0)=>Array.from({length:n},(_,i)=>({k:'pulse',cx:C(c[0]),cy:C(c[1]),r0,r1,pw,w,po,a:i*TAU/n}));
const PISTONS=(r,cols,speed,ph=0,st=.35)=>cols.map((c,i)=>LINE([[c,r-.95],[c,r+.95]],speed,ph+i*st));
const CHASE=(c,speed)=>({k:'chase',sx:C(c[0]),sy:C(c[1]),speed,rad:11});
const LANE=(r,speed,n=1,ph=0,c0=1,c1=7)=>Array.from({length:n},(_,i)=>LINE([[c0,r],[c1,r]],speed,ph+i/n));
const SP=(c,r,P,ph,du)=>({c,r,P,ph,du});

function G(){const g=[];for(let r=0;r<ROWS;r++)g.push(Array(COLS).fill('#'));
 const o={g,fill(r0,r1,c0,c1,ch){for(let r=r0;r<=r1;r++)for(let c=c0;c<=c1;c++)g[r][c]=ch;return o},
  set(c,r,ch){g[r][c]=ch;return o},at(c,r){return g[r][c]},rows(){return g.map(a=>a.join(''))}};return o}
const shuf=(R,a)=>{a=a.slice();for(let i=a.length-1;i>0;i--){const j=R()*(i+1)|0;[a[i],a[j]]=[a[j],a[i]]}return a};
const pickN=(R,a,n)=>shuf(R,a).slice(0,n);
const ri=(R,a,b)=>a+(R()*(b-a+1)|0);
function coins(m,R,n,ok=()=>true){const cand=[];for(let r=1;r<ROWS-1;r++)for(let c=1;c<COLS-1;c++)if(m.at(c,r)==='.'&&ok(c,r))cand.push([c,r]);
 const got=[];for(const p of shuf(R,cand)){if(got.length>=n)break;if(got.every(q=>Math.abs(q[0]-p[0])+Math.abs(q[1]-p[1])>=2)){got.push(p);m.set(p[0],p[1],'o')}}return got}
const wide=(m,r,w,ch)=>m.fill(r,r,4-(w>>1),4+(w>>1),ch);

// ---------- fases feitas à mão (as 8 do protótipo) ----------
const HAND={
 '0-0':()=>({tip:'espere a brecha',map:["#########","#EEEEEEE#","#EEEEEEE#","#.......#","#.......#","#.......#","#.......#","#.......#","#.......#","#.......#","#.......#","#.......#","#SSSSSSS#","#SSSSSSS#","#########"],
  hz:[4,6,8,10].flatMap((r,i)=>LANE(r,115+i*12,1,i%2?.5:0))}),
 '1-7':()=>({tip:'o centro é calmo',map:["#########","###EEE###","###...###","#.......#","#.o...o.#","#.......#","#...o...#","#.......#","#.o...o.#","#.......#","###...###","###SSS###","###SSS###","#########","#########"],
  hz:[0,Math.PI].flatMap(a=>[40,80,120].map(r=>ORB([4,6],r,1.3,a)))}),
 '2-7':()=>({tip:'a água guarda as laranjas',map:["#########","##EEEEE##","#.......#","#.o...o.#","#.......#","#.......#","###CCC###","###CCC###","#.......#","#.o.o.o.#","#.......#","#.......#","##SSSSS##","#########","#########"],
  hz:[...[1,3,5,7].map((c,i)=>LINE([[c,8],[c,11]],110,i%2?.5:0)),...[0,1/3,2/3].map(p=>LOOP([[1,2],[7,2],[7,5],[1,5]],105,p)),LINE([[1,4],[7,4]],150,.25)]}),
 '0-17':()=>({tip:'cada faixa tem seu ritmo',map:["#########","#EEEEEEE#","#.......#","#.......#","#...o...#","#.......#","#.......#","#CCCCCCC#","#.......#","#.......#","#o.....o#","#.......#","#.......#","#SSSSSSS#","#########"],
  hz:[...LANE(12,100,2),...LANE(11,145,1,.3),...LANE(9,175,1,.6),...LANE(8,120,2,.2),...LANE(6,130,2,.1),...LANE(5,185,1),...LANE(3,150,1,.5),...LANE(2,105,2,.35)]}),
 '4-9':()=>({tip:'o anel abre e fecha',map:["#########","###EEE###","#.......#","#.......#","#.o...o.#","#.......#","#...o...#","#.......#","#.o...o.#","#.......#","#.......#","###SSS###","#########","#########","#########"],
  hz:[...RING([4,6],8,28,138,1.9,.55),...LANE(2,95,1),...LANE(10,95,1,.5)]}),
 '3-11':()=>({tip:'os pilões batem em onda',map:["#########","#EE.....#","######..#","#.o.....#","#..######","#CC.....#","######..#","#.....o.#","#..######","#.......#","######..#","#SS...o.#","#########","#########","#########"],
  hz:[1,3,5,7,9,11].flatMap((r,i)=>PISTONS(r,[3,5],72+i*7,i*.2))}),
 '7-7':()=>({tip:'ele te segue, mas não entra na água',map:["#########","#EEEEEEE#","#.......#","#.o...o.#","#.......#","#.......#","#.......#","#...o...#","#.......#","#.......#","#.......#","#.o...o.#","#.......#","#SSSSSSS#","#########"],
  hz:[CHASE([4,5],52),...[[2,3],[6,3],[2,11],[6,11]].map((c,i)=>ORB(c,34,i%2?-2.2:2.2,i))]}),
 '9-19':()=>({tip:'tudo junto agora',map:["#########","##EEEEE##","#.......#","#.o...o.#","#.......#","#...o...#","#.......#","##CCCCC##","#.......#","#.o...o.#","#.......#","#...o...#","#.......#","##SSSSS##","#########"],
  hz:[...RING([4,10],6,24,84,1.7,.7),...LANE(8,135,1),...LANE(12,110,1,.5),CHASE([4,3],48),ORB([4,4],46,1.6,0),ORB([4,4],86,1.6,0),ORB([4,4],86,1.6,Math.PI)]})
};

// ---------- geradores por mundo (d = 0..9 dentro do mundo) ----------
function gLanes(d,R){const m=G().fill(2,12,1,7,'.');wide(m,1,d<4?7:[3,5,7][R()*3|0],'E');wide(m,13,[3,5,7][R()*3|0],'S');
 const hz=[],walls=d<3?[]:pickN(R,[5,7,9],d<7?1:2);
 for(const r of walls){m.fill(r,r,1,7,'#');const gw=d<6?2:1,g=1+(R()*(8-gw)|0);m.fill(r,r,g,g+gw-1,'.')}
 let rows=[3,4,5,6,7,8,9,10,11].filter(r=>!walls.includes(r));
 rows=pickN(R,rows,Math.min(rows.length,3+Math.round(d*.5+R()*.8))).sort((a,b)=>a-b);
 for(const r of rows){const sp=85+d*9+R()*30,n=(d>=4&&R()<.3+d*.04)?2:1;let c0=1,c1=7;
  if(d>=5&&R()<.3){const L=3+(R()*3|0);c0=1+(R()*(8-L)|0);c1=c0+L-1}
  hz.push(...LANE(r,sp,n,R(),c0,c1))}
 coins(m,R,d<1?0:Math.min(5,1+(d*.4|0)+(R()<.5?1:0)),(c,r)=>r>=3&&r<=11);
 return{map:m.rows(),hz}}

function gOrbit(d,R){const m=G().fill(2,11,1,7,'.');if(R()<.5)[[1,2],[7,2],[1,11],[7,11]].forEach(([c,r])=>m.set(c,r,'#'));
 wide(m,1,[3,5][R()*2|0],'E');wide(m,12,[3,5][R()*2|0],'S');
 const hz=[],sg=R()<.5?1:-1,w=(1.05+d*.07)*sg;
 if(d<4||(d===6&&R()<.5)){const c=[4,6.5],radii=d===0?[60]:d===1?[45,95]:[40,80,120],arms=d===1||d===2?1:2;
  for(let a=0;a<arms;a++)radii.forEach((r,i)=>hz.push(ORB(c,r,w*(d>=3&&i===1?-1:1),a*TAU/arms+(d>=2?i*.3:0))))}
 else{const arms=d<7?1:2;[[4,4],[4,9]].forEach((c,j)=>{for(let a=0;a<arms;a++)[36,72].forEach((r,i)=>hz.push(ORB(c,r,w*(j?-1:1)*(d>=8&&i?-1:1),a*TAU/arms+i*.4+j)))})}
 coins(m,R,2+(d*.3|0)+(R()<.5?1:0),(c,r)=>r>=3&&r<=10);
 return{map:m.rows(),hz}}

function gLoop(d,R){const m=G().fill(2,5,1,7,'.').fill(8,11,1,7,'.');wide(m,6,d<5?7:[3,5][R()*2|0],'C');wide(m,7,d<5?7:[3,5][R()*2|0],'C');
 if(m.at(4,6)==='C'&&m.at(4,7)!=='C')m.set(4,7,'C');
 wide(m,1,5,'E');wide(m,12,5,'S');const hz=[],sp=88+d*8;
 for(const[r0,r1]of[[2,5],[8,11]]){const k=1+Math.min(3,(d*.35|0)+(R()<.5?1:0)),ph=R(),dir=R()<.5;
  const pts=[[1,r0],[7,r0],[7,r1],[1,r1]];if(dir)pts.reverse();
  for(let i=0;i<k;i++)hz.push(LOOP(pts,sp+R()*15,ph+i/k));
  if(d>=3&&R()<.75){const rr=r0+1+(R()*2|0);hz.push(LINE([[1,rr],[7,rr]],115+d*6,R()))}
  if(d>=6){const n=1+(d>=8?1:0),p2=R(),inn=[[2,r0+1],[2,r1-1],[6,r1-1],[6,r0+1]];if(!dir)inn.reverse();for(let i=0;i<n;i++)hz.push(LOOP(inn,70+d*5,p2+i/n))}}
 coins(m,R,2+(d*.3|0)+(R()<.5?1:0));
 return{map:m.rows(),hz}}

function gPiston(d,R,boss){const nc=boss?6:d<3?4:d<6?5:6,rows=[11,9,7,5,3,1].slice(0,nc),m=G();let enter=R()<.5?0:1;const ends=[];
 for(let i=0;i<nc;i++){const r=rows[i];m.fill(r,r,1,7,'.');const exit=1-enter;ends.push({r,enter,exit});
  if(i<nc-1)(exit?[6,7]:[1,2]).forEach(c=>m.set(c,r-1,'.'));enter=exit}
 const side=s=>s?[6,7]:[1,2];side(ends[0].enter).forEach(c=>m.set(c,rows[0],'S'));side(ends[nc-1].exit).forEach(c=>m.set(c,ends[nc-1].r,'E'));
 (boss?[2,4]:nc>=5?[2]:[]).forEach(k=>m.set(ends[k].enter?7:1,ends[k].r,'C'));
 const hz=[];for(let i=0;i<nc;i++){const r=rows[i],bad=new Set();for(let c=1;c<=7;c++)if('SEC'.includes(m.at(c,r)))bad.add(c);
  const k=1+(R()<d*.12?1:0)+(d>=6&&R()<.45?1:0),pats=[[4],[3,5],[2,4,6],[3,6],[2,5]].filter(p=>p.length===Math.min(k,3)&&p.every(c=>!bad.has(c)));
  const cols=pats.length?pats[R()*pats.length|0]:[4];hz.push(...PISTONS(r,cols,58+d*5+R()*14,R(),.25+R()*.25))}
 coins(m,R,1+(d*.3|0)+(R()<.5?1:0));
 return{map:m.rows(),hz}}

function gRing(d,R){const m=G().fill(2,11,1,7,'.');wide(m,1,[3,5][R()*2|0],'E');wide(m,12,[3,5][R()*2|0],'S');const hz=[],sg=R()<.5?1:-1;
 if(d<5){hz.push(...RING([4,6.5],4+(d>>1),26,100+d*7,1.5+d*.07,(.45+d*.05)*sg));if(d>=3)hz.push(...LANE(2,90+d*5,1,R()),...LANE(11,90+d*5,1,R()))}
 else{const r1=66+d*1.5;hz.push(...RING([4,4.5],4+(d>=7?1:0),22,r1,1.7+d*.05,.6*sg),...RING([4,9],4+(d>=8?1:0),22,r1,1.7+d*.05,-.6*sg,d>=6?Math.PI:0))}
 coins(m,R,2+(d*.3|0)+(R()<.5?1:0),(c,r)=>r>=3&&r<=10);
 return{map:m.rows(),hz}}

function spRows(sp,rows,P,du,phf){rows.forEach((r,i)=>{for(let c=1;c<=7;c++)sp.push(SP(c,r,P,phf(c,r,i),du))})}
function spCheck(sp,r0,r1,P,du){for(let r=r0;r<=r1;r++)for(let c=1;c<=7;c++)sp.push(SP(c,r,P,(c+r)%2*.5,du))}
function spIslands(sp,R,r0,r1,P,du,f){for(let r=r0;r<=r1;r++)for(let c=1;c<=7;c++)if(R()<f)sp.push(SP(c,r,P,R(),du))}
function spWave(sp,r0,r1,P,du,step){for(let r=r0;r<=r1;r++)for(let c=1;c<=7;c++)sp.push(SP(c,r,P,(r-r0)*step,du))}
function gSprout(d,R){const m=G().fill(2,11,1,7,'.');wide(m,1,[5,7][R()*2|0],'E');wide(m,12,[5,7][R()*2|0],'S');const hz=[],sp=[];
 const rnd=()=>R();
 switch(d){
  case 0:spRows(sp,[5,8],2.0,.45,(c,r,i)=>i*.5);break;
  case 1:spRows(sp,[4,6,8,10],1.9,.5,rnd);break;
  case 2:spCheck(sp,5,8,1.8,.4);break;
  case 3:spWave(sp,3,10,2.2,.5,R()<.5?.3:-.3);break;
  case 4:{const rs=pickN(R,[3,4,6,7,9,10],4).sort();spRows(sp,rs,1.8,.5,rnd);const free=[3,4,5,6,7,8,9,10].filter(r=>!rs.includes(r));hz.push(...LANE(free[R()*free.length|0],110,1,R()));break}
  case 5:spCheck(sp,3,10,1.7,.38);break;
  case 6:spIslands(sp,R,3,10,1.5,.45,.55);break;
  case 7:spWave(sp,3,10,2.0,.5,R()<.5?.3:-.3);hz.push(ORB([4,6.5],60,.9*(R()<.5?1:-1),R()*TAU));break;
  case 8:spCheck(sp,4,9,1.6,.38);hz.push(...LANE(3,130,1,R()),...LANE(10,130,1,R()));break;
  default:spIslands(sp,R,3,10,1.35,.47,.6);hz.push(...LANE(2,120,1,R()),...LANE(11,120,1,R()))}
 coins(m,R,1+(d*.3|0)+(R()<.5?1:0),(c,r)=>r>=3&&r<=10);
 return{map:m.rows(),hz,sp}}

function gCurrent(d,R){const m=G().fill(2,11,1,7,'.');wide(m,1,[5,7][R()*2|0],'E');wide(m,12,[5,7][R()*2|0],'S');const hz=[];
 if(d%2===0){let dir=R()<.5;const rows=[3,4,5,6,7,8,9,10].filter(()=>R()<.85-d*.0);
  for(const r of rows){m.fill(r,r,1,7,dir?'>':'<');if(R()<.55+d*.04)hz.push(STILL([dir?7:1,r]));dir=!dir}
  if(d>=4)pickN(R,rows,1+(d>=8?1:0)).forEach(r=>hz.push(...LANE(r,95+d*6,1,R())))}
 else{const up=d>=5&&R()<.5;m.fill(2,11,3,5,up?'^':'v');
  for(const[c,r]of pickN(R,[[1,4],[2,6],[6,5],[7,8],[1,9],[6,3],[2,10],[7,6]],2+(d>>2)))hz.push(STILL([c,r]));
  pickN(R,[3,5,7,9],2+(d>>2)).forEach(r=>hz.push(...LANE(r,90+d*6,1,R())))}
 coins(m,R,2+(d*.3|0)+(R()<.5?1:0),(c,r)=>r>=3&&r<=10);
 return{map:m.rows(),hz,push:60+d*4}}

function gGator(d,R){const m=G().fill(2,11,1,7,'.');wide(m,1,7,'E');wide(m,12,7,'S');const hz=[];
 const isl=pickN(R,[[2,4],[6,4],[4,6],[2,8],[6,8],[4,9],[1,6],[7,6]],2+(d<5?1:0));isl.forEach(([c,r])=>m.set(c,r,'C'));
 const cs=coins(m,R,3+(d>>2),(c,r)=>r>=3&&r<=10&&isl.every(([a,b])=>Math.abs(a-c)+Math.abs(b-r)>1));
 const free=[];for(let r=3;r<=6;r++)for(let c=2;c<=6;c++)if(m.at(c,r)==='.')free.push([c,r]);
 hz.push(CHASE(free[R()*free.length|0],40+d*3.5));
 if(d>=5){const f2=[];for(let r=7;r<=9;r++)for(let c=2;c<=6;c++)if(m.at(c,r)==='.')f2.push([c,r]);hz.push(CHASE(f2[R()*f2.length|0],34+d*2.5))}
 if(d>=3)pickN(R,cs,1+(d>=7?1:0)).forEach((c,i)=>hz.push(ORB(c,34,i%2?-2.2:2.2,R()*TAU)));
 if(d>=6)hz.push(...LANE(pickN(R,[3,5,7,9,10],1)[0],100+d*4,1,R()));
 return{map:m.rows(),hz}}

// zonas: tempestade (2 zonas) e grande final (3 zonas), separadas por faixas de água
function zone(L,R,r0,r1,kind,s){const{m,hz,sp}=L,hh=(r1-r0+1)*T/2,mid=(r0+r1)/2;
 if(kind==='lanes'){const rows=[];for(let r=r0;r<=r1;r++)rows.push(r);
  pickN(R,rows,Math.max(2,Math.ceil(rows.length*.7))).forEach(r=>hz.push(...LANE(r,95+s*90+R()*20,(s>.6&&R()<.5)?2:1,R())))}
 if(kind==='orb'){const w=(1.3+s*.8)*(R()<.5?1:-1);if(r1-r0>=4){for(let a=0;a<1+(s>.6?1:0);a++)[36,72].forEach((r,i)=>hz.push(ORB([4,mid],r,w,a*Math.PI+i*.5)))}
  else[[2,mid],[6,mid]].forEach((c,j)=>hz.push(ORB(c,Math.min(40,hh-14),w*(j?-1:1),R()*TAU)))}
 if(kind==='spikes'){const P=1.9-s*.4;if(R()<.5)spCheck(sp,r0,r1,P,.4);else{const rows=[];for(let r=r0;r<=r1;r++)rows.push(r);spRows(sp,rows,P,.5,(c,r,i)=>i*.33)}}
 if(kind==='current'){let dir=R()<.5;for(let r=r0;r<=r1;r++){m.fill(r,r,1,7,dir?'>':'<');if(R()<.5+.4*s)hz.push(STILL([dir?7:1,r]));dir=!dir}L.push=65+s*30}
 if(kind==='loops'){const k=2+(s>.7?1:0),ph=R(),pts=[[1,r0],[7,r0],[7,r1],[1,r1]];if(R()<.5)pts.reverse();for(let i=0;i<k;i++)hz.push(LOOP(pts,95+s*45,ph+i/k));hz.push(LINE([[2,mid],[6,mid]],90+s*50,R()))}
 if(kind==='gator'){hz.push(CHASE([R()<.5?2:6,mid],40+s*22));hz.push(ORB([4,mid],36,(1.8+s)*(R()<.5?1:-1),R()*TAU))}
 if(kind==='ring')hz.push(...RING([4,mid],4+(s>.5?1:0),18,hh-14,1.6+s*.6,.6*(R()<.5?1:-1)));
 coins(m,R,1+(R()<s?1:0),(c,r)=>r>=r0&&r<=r1);}
const KINDS=['lanes','orb','spikes','current','ring'];
// fase-chefe: três provas do mundo separadas por duas faixas de água, da mais fácil (embaixo) à mais difícil (em cima)
function gBoss(w,R){if(w===3)return gPiston(9,R,true);
 const m=G().fill(2,12,1,7,'.');wide(m,1,5,'E');wide(m,13,5,'S');m.fill(5,5,1,7,'C');m.fill(9,9,1,7,'C');
 const L={m,hz:[],sp:[]},Z=[[2,4],[6,8],[10,12]],one={0:'lanes',1:'orb',2:'loops',4:'ring',5:'spikes',6:'current',7:'gator'}[w];
 const K=one?[one,one,one]:pickN(R,KINDS,3);Z.forEach((z,i)=>zone(L,R,z[0],z[1],K[i],.62+(2-i)*.12));
 return{map:m.rows(),hz:L.hz,sp:L.sp,push:L.push,tip:'chefe: três provas, duas águas'}}
function gStorm(d,R){const m=G().fill(2,12,1,7,'.');wide(m,1,[5,7][R()*2|0],'E');wide(m,13,[5,7][R()*2|0],'S');m.fill(7,7,1,7,'C');
 const L={m,hz:[],sp:[]},s=.3+d*.06,ks=pickN(R,KINDS,2);zone(L,R,2,6,ks[0],s);zone(L,R,8,12,ks[1],s);
 return{map:m.rows(),hz:L.hz,sp:L.sp,push:L.push}}
function gFinal(d,R){const m=G().fill(2,12,1,7,'.');wide(m,1,[5,7][R()*2|0],'E');wide(m,13,[5,7][R()*2|0],'S');m.fill(5,5,1,7,'C');m.fill(9,9,1,7,'C');
 const L={m,hz:[],sp:[]},s=.45+d*.055,ks=pickN(R,KINDS,3),Z=[[2,4],[6,8],[10,12]];
 Z.forEach((z,i)=>zone(L,R,z[0],z[1],ks[i],s));
 if(d>=2){const z=Z[R()*3|0];L.hz.push(CHASE([R()<.5?2:6,z[0]+1],38+s*25))}
 return{map:m.rows(),hz:L.hz,sp:L.sp,push:L.push}}

const WORLDS=[
 {name:'Margem',desc:'Faixas de espinhos indo e vindo',col:'#6fcfc4',gen:gLanes,
  names:['Corredor','Faixa de pedestre','Vai e vem','Hora do rush','Zigue-zague','Mão dupla','Pista molhada','Sinal fechado','Contramão','Faixa exclusiva','Engarrafamento','Rotatória','Atalho','Ponte estreita','Lombada','Retorno','Ultrapassagem','Trânsito','Fila dupla','Avenida'],
  tips:['espere a brecha','atravesse quando passar','cada faixa no seu tempo','a parede guia o caminho','dois de cada vez','nem todos vão até o fim','olhe a próxima faixa antes','pare perto da parede','rápido não é pressa','cada faixa tem seu ritmo']},
 {name:'Redemoinho',desc:'Espinhos girando em volta de um centro',col:'#8fd06a',gen:gOrbit,
  names:['Ciranda','Roda-gigante','Ponteiros','Gira-gira','Catavento','Carrossel','Hélice','Redemoinho','Pião','Bambolê','Ventilador','Dois redemoinhos','Roda d’água','Rodopio','Parafuso','Tornado manso','Liquidificador','Batedeira','Furacão','Olho do furacão'],
  tips:['ande junto com a roda','entre pelo vão','um gira para cada lado','o centro é calmo','dois redemoinhos, um caminho','siga o ponteiro','espere o vão abrir','contra a corrente','o meio é o porto','gire com eles']},
 {name:'Lagoa',desc:'Rondas em volta das salas',col:'#5fb6e0',gen:gLoop,
  names:['Volta na lagoa','Cerca viva','Ronda','Vigia','Sentinela','Guarita','Patrulha','Duas margens','Quarteirão','Quadra','Cerca elétrica','Carrossel de pedra','Pátio','Muralha','Labirinto raso','Pedalinho','Dique','Fortaleza','Ilhados','Castelo da lagoa'],
  tips:['siga a ronda de longe','corte pelo meio','a água é pausa','a água guarda as laranjas','eles nunca param','ande atrás da patrulha','dois sentidos','olhe os cantos','a muralha anda','respire na água']},
 {name:'Pilões',desc:'Corredores com pilões batendo',col:'#e0b25f',gen:gPiston,
  names:['Bate-estaca','Pilão','Socador','Martelinho','Prensa','Carimbo','Pisão','Marreta','Esmaga-esmaga','Britadeira','Moenda','Caracol','Engrenagem','Fábrica','Linha de montagem','Moinho','Bigorna','Forja','Serpentina','Usina'],
  tips:['passe quando subir','um de cada vez','pare entre os dois','ritmo é tudo','a onda vai e volta','os pilões batem em onda','espere no vão','não corra no corredor','conte até dois','serpente sem pressa']},
 {name:'Respiração',desc:'Anéis que abrem e fecham',col:'#e07fa8',gen:gRing,
  names:['Inspira','Expira','Bocejo','Coração','Soluço','Pulso','Balão','Bolha','Sopro','Respiração','Pulmão','Sanfona','Água-viva','Fole','Eco','Abre e fecha','Batimento','Maré alta','Suspiro fundo','Grande fôlego'],
  tips:['entre quando abrir','saia quando fechar','respire junto','fique longe do centro','o anel abre e fecha','dois corações','um abre, o outro fecha','espere a expiração','abre, passa, fecha','fôlego longo']},
 {name:'Brotos',desc:'O chão espeta no ritmo',col:'#c7d65a',gen:gSprout,
  names:['Brotou','Duas fileiras','Xadrez','Canteiro','Onda','Horta','Pipoca','Tabuleiro','Pisca-pisca','Campo minado','Semeadura','Maré de espinhos','Colheita','Metrônomo','Relógio','Cacto','Ouriço','Plantação','Espinheiro','Jardim proibido'],
  tips:['o chão avisa antes','pise no que dormiu','casa sim, casa não','siga a onda','olhe as pontinhas','pule de casa em casa','o chão pisca','ande atrás da onda','ninguém fica parado','o chão tem ritmo']},
 {name:'Correnteza',desc:'A água empurra a capivara',col:'#4fa3c7',gen:gCurrent,
  names:['Correnteza','Rio abaixo','Contra a maré','Remanso','Cachoeira','Corredeira','Esteira','Canal','Rio acima','Vai na onda','Afluente','Desvio','Rodovia de água','Cruzamento','Comporta','Turbilhão','Enchente','Maré cheia','Pororoca','Encontro das águas'],
  tips:['a água empurra','não se deixe levar','cada faixa um sentido','corte em diagonal','firme o dedo','nade contra','a margem é segura','a corrente leva ao espinho','ande devagar','a maré manda']},
 {name:'Jacaré',desc:'Ele te persegue',col:'#3d8a4a',gen:gGator,
  names:['Olho nele','Pega-pega','Esconde-esconde','Banho de rio','Tocaia','Espreita','Faro','Jacaré','Ilhas','Dois jacarés','Fuga','Cerco','Emboscada','Rastro','Fome','Dente afiado','Caçada','Bote','Rei do brejo','Ninho do jacaré'],
  tips:['ele te segue, mas não entra na água','pule de ilha em ilha','ele é mais lento','laranja com segurança','a água é sua casa','dois agora','dê a volta nele','não pare no seco','ele nunca desiste','corra em círculo']},
 {name:'Tempestade',desc:'Duas ideias por fase',col:'#9b8ce0',gen:gStorm,
  names:['Trovoada','Ventania','Garoa','Granizo','Relâmpago','Chuvarada','Enxurrada','Vendaval','Raio duplo','Rajada','Tromba-d’água','Neblina','Trovão','Aguaceiro','Ciclone','Tufão','Monção','Dilúvio','Olho da tempestade','Tempestade perfeita'],
  tips:['metade e metade','respire na água do meio','cada metade um jeito','não pare no meio','olhe a próxima metade','rápido e preciso','a água divide','tempestade dobrada','sem pressa no meio','o olho é calmo']},
 {name:'Grande final',desc:'Três provas seguidas',col:'#ff9a1f',gen:gFinal,
  names:['Tudo junto','Revisão','Prova final','Maratona','Três atos','Sem fôlego','Último gole','Quase lá','Por um fio','Reta final','Contagem','Teste de fogo','Desafio','Persistência','Paciência','Teimosia','Último suspiro','Linha de chegada','Tudo ou nada','Grande final'],
  tips:['três provas','tudo que você aprendeu','uma de cada vez','a água salva','não desista','quase no fim','respira','falta pouco','um fio de sorte','tudo junto agora']}
];

function prep(h){h.rad=h.rad||9;if(h.k!=='line'&&h.k!=='loop')return;const p=h.pts.slice();if(h.k==='loop')p.push(p[0]);h.seg=[];h.len=0;
 for(let i=0;i<p.length-1;i++){const l=Math.hypot(p[i+1][0]-p[i][0],p[i+1][1]-p[i][1]);h.seg.push([p[i],p[i+1],l]);h.len+=l}}
function hpos(h,t){
 if(h.k==='chase')return[h.x,h.y];
 if(h.k==='orb'){const a=h.a+h.w*t;return[h.cx+Math.cos(a)*h.r,h.cy+Math.sin(a)*h.r]}
 if(h.k==='pulse'){const r=h.r0+(h.r1-h.r0)*(.5-.5*Math.cos(h.pw*t+h.po)),a=h.a+h.w*t;return[h.cx+Math.cos(a)*r,h.cy+Math.sin(a)*r]}
 let s;if(h.k==='loop')s=((h.phase*h.len+h.speed*t)%h.len+h.len)%h.len;
 else{const L2=2*h.len;s=((h.phase*L2+h.speed*t)%L2+L2)%L2;if(s>h.len)s=L2-s}
 for(const[a,b,l]of h.seg){if(s<=l){const f=l?s/l:0;return[a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f]}s-=l}
 const e=h.seg[h.seg.length-1][1];return[e[0],e[1]]}
// broto: 0 = dormindo, 1 = avisando (vai subir), 2 = de pé (mata)
const WARN=.4;
function spState(s,t){const f=((t/s.P+s.ph)%1+1)%1;if(f<s.du)return 2;return (1-f)*s.P<WARN?1:0}

const SPEED=[1,1.15,1.3,1.45];
const PER=20;
function level(w,i,att){const W_=WORLDS[w],key=w+'-'+i,seed=att%100,f=SPEED[Math.floor(att/100)]||1,R=rng((w+1)*100003+i*7919+seed*104729),boss=i===PER-1;
 const L=HAND[key]&&!att?HAND[key]():boss?gBoss(w,R):W_.gen(Math.floor(i/2),R);L.sp=L.sp||[];L.hz.forEach(prep);
 if(f!==1){for(const h of L.hz){if(h.k==='line'||h.k==='loop')h.speed*=f;else if(h.k==='orb')h.w*=f;else if(h.k==='pulse'){h.w*=f;h.pw*=f}}for(const s of L.sp)s.P/=f}
 return Object.assign(L,{w,i,boss,name:W_.names[i],tip:L.tip||W_.tips[Math.min(9,Math.floor(i/2))],hand:!!(HAND[key]&&!att)})}
function build(att){const out=[];for(let w=0;w<WORLDS.length;w++)for(let i=0;i<PER;i++)out.push(level(w,i,att?att[w*PER+i]||0:0));return out}

const API={PER,T,COLS,ROWS,W,H,TAU,C,WORLDS,HAND,level,build,hpos,spState,WARN,rng};
if(typeof module!=='undefined')module.exports=API;else root.CD=API;
})(this);
