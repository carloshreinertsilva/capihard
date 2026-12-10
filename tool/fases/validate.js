// Robô que prova que cada fase tem solução (busca no espaço-tempo, mais lento e cuidadoso que um jogador),
// calibra a dificuldade e grava o caminho-fantasma e a boia de cada fase.
// Uso: node validate.js search <mundo0> <mundo1>...   -> res-<w>.json (tentativa escolhida por fase)
//      node validate.js final                          -> extra.json (att, ghost, boia) para o build
const CD=require('./levels.js');const fs=require('fs');
const {T,COLS,ROWS,W,H,PER,hpos,spState}=CD;
const g=5,GW=W/g,GH=H/g,N=GW*GH,DT=.06;
const DIRS={'<':[-1,0],'>':[1,0],'^':[0,-1],'v':[0,1]};

function solve(lv,{margin=3,v=100,dt=DT,maxT=80,order=null,path=false,warn=false,spInset=null,pre=0}={}){
 const inset=spInset!=null?spInset:Math.max(-8,4-(margin-3)*.5);
 const tile=(x,y)=>{const c=Math.floor(x/T),r=Math.floor(y/T);return(r>=0&&r<ROWS&&c>=0&&c<COLS)?lv.map[r][c]:'#'};
 const free=(x,y)=>[[x-10,y-10],[x+10,y-10],[x-10,y+10],[x+10,y+10]].every(([a,b])=>tile(a,b)!=='#');
 const cx=i=>(i%GW)*g+g/2,cy=i=>Math.floor(i/GW)*g+g/2;
 const pass=new Uint8Array(N);for(let i=0;i<N;i++)pass[i]=free(cx(i),cy(i))?1:0;
 const push=lv.push||70;const ins=[[0,0]];for(let k=0;k<8;k++){const a=k*Math.PI/4;ins.push([Math.cos(a),Math.sin(a)])}
 const moves=new Array(N);
 for(let i=0;i<N;i++){if(!pass[i])continue;const d=DIRS[tile(cx(i),cy(i))]||[0,0];const set=new Set();
  for(const[ix,iy]of ins){const dx=Math.round((ix*v+d[0]*push)*dt/g),dy=Math.round((iy*v+d[1]*push)*dt/g);
   const x=(i%GW)+dx,y=Math.floor(i/GW)+dy;if(x<0||y<0||x>=GW||y>=GH)continue;const j=y*GW+x;if(pass[j])set.add(j);else set.add(i)}
  moves[i]=[...set]}
 const pick=ch=>{const ts=[];lv.map.forEach((row,r)=>[...row].forEach((c,cc)=>{if(c===ch)ts.push([cc,r])}));if(!ts.length)return null;
  const ax=ts.reduce((s,a)=>s+a[0],0)/ts.length,ay=ts.reduce((s,a)=>s+a[1],0)/ts.length;ts.sort((a,b)=>Math.hypot(a[0]-ax,a[1]-ay)-Math.hypot(b[0]-ax,b[1]-ay));return[(ts[0][0]+.5)*T,(ts[0][1]+.5)*T]};
 const sp=pick('S');const idx=(x,y)=>Math.floor(y/g)*GW+Math.floor(x/g);
 const coins=[];lv.map.forEach((row,r)=>[...row].forEach((c,cc)=>{if(c==='o')coins.push([(cc+.5)*T,(r+.5)*T])}));
 const got=coins.map(()=>false);let nextK=0;
 let F=new Uint8Array(N);F[idx(sp[0],sp[1])]=1;
 const hz=lv.hz.filter(h=>h.k!=='chase');
 const U=new Uint8Array(N);const hist=[];
 function mark(t){U.fill(0);
  for(const tt of[t,t-dt/2]){for(const h of hz){const[hx,hy]=hpos(h,tt),R=h.rad+margin;
   const x0=Math.max(0,Math.floor((hx-R-8)/g)),x1=Math.min(GW-1,Math.floor((hx+R+8)/g)),y0=Math.max(0,Math.floor((hy-R-8)/g)),y1=Math.min(GH-1,Math.floor((hy+R+8)/g));
   for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){const px=x*g+g/2,py=y*g+g/2,qx=Math.max(px-8,Math.min(hx,px+8)),qy=Math.max(py-8,Math.min(hy,py+8));
    if((hx-qx)**2+(hy-qy)**2<R*R)U[y*GW+x]=1}}
   for(const s of lv.sp){if(spState(s,tt)<(warn?1:2)&&!(pre&&[.25,.5,.75,1].some(k=>spState(s,tt+pre*k)===2)))continue;const rx0=s.c*T+inset,rx1=(s.c+1)*T-inset,ry0=s.r*T+inset,ry1=(s.r+1)*T-inset;
    const x0=Math.max(0,Math.floor((rx0-8)/g)),x1=Math.min(GW-1,Math.floor((rx1+8)/g)),y0=Math.max(0,Math.floor((ry0-8)/g)),y1=Math.min(GH-1,Math.floor((ry1+8)/g));
    for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){const px=x*g+g/2,py=y*g+g/2;if(px+8>rx0&&px-8<rx1&&py+8>ry0&&py-8<ry1)U[y*GW+x]=1}}}}
 let t=0;
 for(let step=0;t<maxT;step++){t+=dt;const NF=new Uint8Array(N);let any=0;const par=path?new Int16Array(N).fill(-1):null;
  for(let i=0;i<N;i++)if(F[i])for(const j of moves[i])if(!NF[j]){NF[j]=1;if(par)par[j]=i}
  mark(t);for(let i=0;i<N;i++){if(NF[i]&&U[i])NF[i]=0;if(NF[i])any=1}
  if(!any)return{ok:false,t,why:'preso'};
  F=NF;if(par)hist.push(par);
  if(got.includes(false)){const list=order?[order[nextK]]:coins.map((_,c)=>c);
   for(const c of list){if(got[c])continue;const[ox,oy]=coins[c];const keep=new Uint8Array(N);let hit=0;
    for(let y=Math.floor((oy-16)/g);y<=Math.floor((oy+16)/g);y++)for(let x=Math.floor((ox-16)/g);x<=Math.floor((ox+16)/g);x++){const i=y*GW+x;if(F[i]&&Math.hypot(x*g+g/2-ox,y*g+g/2-oy)<15){keep[i]=1;hit=1}}
    if(hit){F=keep;got[c]=true;nextK++;break}}}
  else{for(let i=0;i<N;i++)if(F[i]&&tile(cx(i),cy(i))==='E'){
   if(!path)return{ok:true,t};let c=i;const cells=[c];for(let k=hist.length-1;k>=0;k--){c=hist[k][c];cells.unshift(c)}
   return{ok:true,t,cells:cells.map(c=>[c%GW,Math.floor(c/GW)])}}}}
 return{ok:false,t,why:'tempo'}}

// a ordem das laranjas pode importar: se a gulosa falhar, tenta algumas ordens
function solveAny(lv,opt={}){let r=solve(lv,opt);if(r.ok)return r;
 const n=lv.map.join('').split('o').length-1;if(n<2)return r;const R=CD.rng(7);
 for(let k=0;k<20;k++){const o=[...Array(n).keys()].sort(()=>R()-.5);r=solve(lv,{...opt,order:o});if(r.ok)return r}return r}

function waterSafe(lv){for(const h of lv.hz){if(h.k==='chase')continue;for(let t=0;t<40;t+=.05){const[x,y]=hpos(h,t);
  for(let r=0;r<ROWS;r++)for(let c=0;c<COLS;c++){if(!'SEC'.includes(lv.map[r][c]))continue;
   const qx=Math.max(c*T,Math.min(x,c*T+T)),qy=Math.max(r*T,Math.min(y,r*T+T));if((x-qx)**2+(y-qy)**2<(h.rad+2)**2)return false}}}
 for(const s of lv.sp)if('SEC'.includes(lv.map[s.r][s.c]))return false;return true}

// boia: ponto do caminho, perto da metade, onde nenhum espinho passa nunca
function boiaOf(lv,cells){const L=cells.length,hz=lv.hz.filter(h=>h.k!=='chase');
 const okAt=(x,y)=>{const ch=lv.map[Math.floor(y/T)][Math.floor(x/T)];if(ch!=='.'&&ch!=='o')return false;
  for(const s of lv.sp){const x0=s.c*T,y0=s.r*T;if(x+10>x0&&x-10<x0+T&&y+10>y0&&y-10<y0+T)return false}
  for(const h of hz)for(let t=0;t<60;t+=.05){const[hx,hy]=hpos(h,t),qx=Math.max(x-8,Math.min(hx,x+8)),qy=Math.max(y-8,Math.min(hy,y+8));if((hx-qx)**2+(hy-qy)**2<(h.rad+7)**2)return false}
  return true};
 for(let d=0;d<=.22;d+=.02)for(const f of[.5+d,.5-d]){const c=cells[Math.floor(L*f)];if(!c)continue;const x=c[0]*g+g/2,y=c[1]*g+g/2;if(okAt(x,y))return[Math.round(x),Math.round(y)]}
 // não achou no caminho: procura no mapa todo o ponto seguro mais perto do meio do caminho
 const mid=cells[Math.floor(L*.5)],mx=mid[0]*g+g/2,my=mid[1]*g+g/2;const cand=[];
 for(let y=10;y<H;y+=5)for(let x=10;x<W;x+=5)cand.push([x,y,Math.hypot(x-mx,y-my)]);cand.sort((a,b)=>a[2]-b[2]);
 const sp=lv.map.findIndex(r=>r.includes('S')),ep=lv.map.findIndex(r=>r.includes('E'));
 for(const[x,y,dd]of cand){if(dd>160)break;const r=Math.floor(y/T);if(Math.abs(r-sp)<2||Math.abs(r-ep)<2)continue;if(okAt(x,y))return[x,y]}
 return null}

function folgaOf(lv){if(!waterSafe(lv)||!solve(lv).ok)return -1;let f=3;for(const mg of[6,9,12,16,20,26]){if(solve(lv,{margin:mg}).ok)f=mg;else break}return f}
const target=(w,i)=>i===PER-1?3:Math.max(3,26-i*24/(PER-2)-w*.8);
module.exports={solve,solveAny,waterSafe,boiaOf};

if(require.main===module){const cmd=process.argv[2];
 if(cmd==='search'){for(const w of process.argv.slice(3).map(Number)){const res=[];
  for(let i=0;i<PER;i++){const tg=target(w,i);let best=null;
   if(CD.HAND[w+'-'+i])best={a:0,f:folgaOf(CD.level(w,i,0))};
   else for(let fi=0;fi<4&&!(best&&best.f<=tg+.01&&best.f>=tg-3);fi++)for(let sd=0;sd<12;sd++){const a=fi*100+sd,f=folgaOf(CD.level(w,i,a));if(f<0)continue;
     if(!best||Math.abs(f-tg)<Math.abs(best.f-tg)-.01)best={a,f};if(best.f<=tg+.01&&best.f>=tg-3)break}
   res.push(best||{a:0,f:-1});console.log(`${w+1}-${i+1} att=${best?best.a:'-'} folga=${best?best.f:'SEM'} alvo=${tg.toFixed(0)}`)}
  fs.writeFileSync(`${__dirname}/calibragem/res-${w}.json`,JSON.stringify(res))}}
 if(cmd==='final'){const att=[],ghost=[],boia=[],rep=[];
  for(let w=0;w<CD.WORLDS.length;w++){const res=JSON.parse(fs.readFileSync(`${__dirname}/calibragem/res-${w}.json`));
   res.forEach((r,i)=>{att.push(r.a);const lv=CD.level(w,i,r.a);let s;
    // caminho-fantasma: o mais folgado que der, desviando também dos brotos que estão avisando,
    // para que quem segue logo atrás da fantasma não morra por um passo de atraso
    let usado;for(const o of[{margin:9,warn:true,spInset:-2},{margin:6,warn:true,spInset:-2},{margin:6,warn:true,spInset:0},{margin:4,warn:true,spInset:0},{margin:4,warn:true,spInset:2},{margin:3,warn:true},{margin:6,spInset:-2,pre:.2},{margin:6,spInset:0,pre:.15},{margin:4,spInset:0,pre:.12},{margin:3,spInset:0,pre:.1},{margin:3,spInset:1,pre:.08},{margin:6,pre:.06},{margin:4,pre:.06},{margin:3,pre:.06},{margin:3,pre:.04},{margin:3,spInset:5.5,pre:.06},{margin:3,spInset:6,pre:.06},{margin:3,spInset:6,pre:.03},{margin:6},{margin:3}]){s=solveAny(lv,{...o,path:true});if(s.ok){usado=JSON.stringify(o);break}}
    if(s.ok){ghost.push(s.cells.map(([x,y])=>String.fromCharCode(256+x,256+y)).join(''));boia.push(boiaOf(CD.level(w,i,r.a),s.cells))}
    else{ghost.push('');boia.push(null)}
    rep.push(`${w+1}-${i+1} ${lv.name} folga=${r.f} caminho=${s.ok?s.t.toFixed(1)+"s "+usado:"NÃO"} boia=${boia[boia.length-1]?'sim':'não'}`)})}
  fs.writeFileSync(`${__dirname}/extra.json`,JSON.stringify({att,ghost,boia}));console.log(rep.join('\n'))}}
