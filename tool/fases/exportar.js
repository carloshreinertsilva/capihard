// Exporta as 200 fases (com caminho-fantasma e boia) para assets/fases.json, que o jogo lê.
// Uso: node tool/fases/validate.js final && node tool/fases/exportar.js
const CD=require('./levels.js'),fs=require('fs'),path=require('path');
const ex=JSON.parse(fs.readFileSync(path.join(__dirname,'extra.json'),'utf8'));
const r3=v=>Math.round(v*1000)/1000;
function hz(h){const b={k:h.k,rad:h.rad};
 if(h.k==='line'||h.k==='loop')return{...b,pts:h.pts.map(p=>p.map(r3)),speed:r3(h.speed),phase:r3(h.phase)};
 if(h.k==='orb')return{...b,cx:r3(h.cx),cy:r3(h.cy),r:r3(h.r),w:r3(h.w),a:r3(h.a)};
 if(h.k==='pulse')return{...b,cx:r3(h.cx),cy:r3(h.cy),r0:h.r0,r1:r3(h.r1),pw:r3(h.pw),w:r3(h.w),po:r3(h.po),a:r3(h.a)};
 if(h.k==='chase')return{...b,sx:h.sx,sy:h.sy,speed:r3(h.speed)};throw new Error(h.k)}
const levels=CD.build(ex.att).map((l,k)=>({w:l.w,i:l.i,boss:l.boss,hand:l.hand,name:l.name,tip:l.tip,map:l.map,push:l.push||70,
 hz:l.hz.map(hz),sp:l.sp.map(s=>[s.c,s.r,r3(s.P),r3(s.ph),s.du]),
 ghost:Buffer.from([...ex.ghost[k]].map(ch=>ch.charCodeAt(0)-256)).toString('base64'),boia:ex.boia[k]}));
const worlds=CD.WORLDS.map(w=>({name:w.name,desc:w.desc,col:w.col}));
const out=path.join(__dirname,'..','..','assets','fases.json');
fs.writeFileSync(out,JSON.stringify({ghostStep:.06,warn:CD.WARN,per:CD.PER,worlds,levels}));
console.log('ok',levels.length,'fases,',fs.statSync(out).size,'bytes');
