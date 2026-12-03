/* =========================================================
   PIC2REEL APP: home page, photo library, brand
   ========================================================= */
/* ---------- brand mark drawn on every post, story and reel ---------- */
const P2R_URL=location.protocol.startsWith('http')?location.origin+location.pathname:'https://dailybreadcircle.pages.dev/pic2reel/';
const P2R_BRANDS={
  pic2reel:{label:'Pic2Reel',name:'Pic2Reel',noFrom:true,tag:'Pic2Reel',logo:'p2r',link:P2R_URL,
    cta:'Made free with Pic2Reel. Turn any photo into a verse reel',wa:'Make your own free on Pic2Reel',ig:'Made with Pic2Reel, free.'},
  dbc:{label:'Daily Bread Circle',name:'Daily Bread Circle',tag:'DailyBreadCircle',logo:'dbc',link:'https://dailybreadcircle.pages.dev',
    cta:'Read a verse every day, learn the Bible and make your own verse card free on Daily Bread Circle',
    wa:'Join me on Daily Bread Circle, a daily Bible verse community',ig:'Make your own verse card free, link in bio.'}};
function brandSaved(){return lsGet('p2r_brand',{mode:'pic2reel'});}
function brandInfo(){
  const b=brandSaved();
  if(b.mode==='none') return {none:true,name:'',tag:'',link:'',cta:'',wa:'',ig:''};
  if(b.mode==='custom'){const name=(b.name||'').trim(),tag=((b.tag||name)||'').replace(/[^A-Za-z0-9_]/g,''),link=(b.link||'').trim();
    return {custom:true,name,tag,link,logo:b.logo?'img':null,cta:name?'Follow '+name+' for more':'',wa:name?'From '+name:'',greet:'friends',ig:name?'Follow '+name+' for a verse every day.':''};}
  if(b.mode==='dbc'&&!lsGet('p2r_dbc',0)) return P2R_BRANDS.pic2reel;
  return P2R_BRANDS[b.mode]||P2R_BRANDS.pic2reel;
}
let brandImg=null,brandImgSrc=null;
async function loadBrandImg(){const b=brandSaved();const src=b.mode==='custom'&&b.logo?b.logo:null;
  if(src===brandImgSrc)return;brandImgSrc=src;brandImg=src?await loadImg(src):null;}
const P2R_PLAY='M21 18.5v11l9.5-5.5z';
function drawP2R(c,x,y,s){
  c.save();c.translate(x,y);c.scale(s/48,s/48);
  const g=c.createLinearGradient(0,0,48,48);g.addColorStop(0,'#FF6B5B');g.addColorStop(1,'#E9B949');
  c.fillStyle=g;rr(c,0,0,48,48,12);c.fill();
  c.shadowColor='transparent';c.strokeStyle='#fff';c.lineWidth=2.8;rr(c,10,13,28,22,5);c.stroke();
  c.fillStyle='#fff';c.fill(new Path2D(P2R_PLAY));
  c.restore();
}
function p2rSVG(s=36){return `<svg width="${s}" height="${s}" viewBox="0 0 48 48" aria-hidden="true"><defs><linearGradient id="p2rg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FF6B5B"/><stop offset="1" stop-color="#E9B949"/></linearGradient></defs><rect width="48" height="48" rx="12" fill="url(#p2rg)"/><rect x="10" y="13" width="28" height="22" rx="5" fill="none" stroke="#fff" stroke-width="2.8"/><path d="${P2R_PLAY}" fill="#fff"/></svg>`;}
function drawBrandMark(c,W,H){
  const B=brandInfo(); if(B.none) return;
  const hasLogo=B.logo==='p2r'||B.logo==='dbc'||(B.logo==='img'&&brandImg);
  if(!hasLogo&&!B.name) return;
  const story=H/W>1.5, s=Math.round(W*0.05), y=story?H-W*0.115:H-W*0.055;
  c.save();c.font=`600 ${Math.round(W*0.034)}px Fraunces, Georgia, serif`;c.textBaseline='middle';
  let lw=0;if(hasLogo)lw=B.logo==='img'?Math.min(s*3,s*brandImg.width/brandImg.height):s;
  const gap=hasLogo&&B.name?W*0.022:0, tw=B.name?c.measureText(B.name).width:0, x=(W-(lw+gap+tw))/2;
  c.shadowColor='rgba(0,0,0,0.55)';c.shadowBlur=14;
  if(B.logo==='dbc')drawLogo(c,x,y-s/2,s);
  else if(B.logo==='p2r')drawP2R(c,x,y-s/2,s);
  else if(hasLogo)c.drawImage(brandImg,x,y-s/2,lw,s);
  if(B.name){c.fillStyle='#FFFFFF';c.fillText(B.name,x+lw+gap,y+2);}
  c.restore();
}

/* ---------- my photos: kept on this phone (IndexedDB) ---------- */
const LIB={db:null,urls:{}};
function libDB(){if(!LIB.db)LIB.db=new Promise((res,rej)=>{try{const r=indexedDB.open('pic2reel',1);
  r.onupgradeneeded=()=>r.result.createObjectStore('photos',{keyPath:'id',autoIncrement:true});
  r.onsuccess=()=>res(r.result);r.onerror=()=>rej(r.error);}catch(e){rej(e);}});return LIB.db;}
const libMem=[];// used only when this browser cannot store photos
async function libAll(){
  try{const db=await libDB();return await new Promise((res,rej)=>{const q=db.transaction('photos').objectStore('photos').getAll();
    q.onsuccess=()=>res(q.result.map(x=>({id:x.id,title:x.title||'Photo',url:LIB.urls[x.id]||(LIB.urls[x.id]=URL.createObjectURL(x.blob))})).reverse());q.onerror=()=>rej(q.error);});}
  catch(e){return libMem.slice().reverse();}
}
async function libAdd(blob,title){
  try{const db=await libDB();return await new Promise((res,rej)=>{const q=db.transaction('photos','readwrite').objectStore('photos').add({blob,title,added:Date.now()});
    q.onsuccess=()=>{const id=q.result;LIB.urls[id]=URL.createObjectURL(blob);res({id,title,url:LIB.urls[id]});};q.onerror=()=>rej(q.error);});}
  catch(e){const x={id:'m'+libMem.length,title,url:URL.createObjectURL(blob)};libMem.push(x);return x;}
}
async function libDel(id){
  try{const db=await libDB();await new Promise((res,rej)=>{const q=db.transaction('photos','readwrite').objectStore('photos').delete(id);q.onsuccess=res;q.onerror=()=>rej(q.error);});}
  catch(e){const i=libMem.findIndex(x=>x.id===id);if(i>=0)libMem.splice(i,1);}
}
function cleanTitle(n){return String(n||'Photo').replace(/\.[a-z0-9]+$/i,'').replace(/[_-]+/g,' ').slice(0,40)||'Photo';}
async function libAddFiles(files){const out=[];for(const f of files){try{const b=await shrinkImage(f,1800);out.push(await libAdd(b,cleanTitle(f.name)));}catch(e){toast('Could not read '+f.name);}}return out;}
function libPicker(onPick){
  const picked=[];
  const s=sheet(`<div class="row between"><h2>My photos</h2><button class="icon-btn" type="button" data-close aria-label="Close">${ic('close')}</button></div>
    <p class="small muted" style="margin:4px 0 12px">Tap one or several. Several photos make a reel that moves from one to the next.</p>
    <div class="lib-grid" id="lp-grid"></div>
    <div class="lp-bar"><label class="btn">${ic('plus',18)} Add from phone<input type="file" id="lp-add" accept="image/*" multiple class="hide"></label>
      <button class="btn pri" type="button" id="lp-ok" disabled>Add photos</button></div>`);
  const fill=async()=>{const list=await libAll(),g=$('#lp-grid',s.el);
    g.innerHTML=list.length?list.map(x=>`<button type="button" class="lib-tile" data-id="${x.id}"><img src="${esc(x.url)}" alt="${esc(x.title)}"><span class="lib-n"></span></button>`).join(''):'<p class="small muted">No photos yet. Add your best photos once and use them again and again.</p>';
    $$('.lib-tile',g).forEach(b=>b.onclick=()=>{const x=list.find(y=>String(y.id)===b.dataset.id),i=picked.indexOf(x.url);if(i>=0)picked.splice(i,1);else picked.push(x.url);
      $$('.lib-tile',g).forEach(t=>{const u=list.find(y=>String(y.id)===t.dataset.id).url,k=picked.indexOf(u);t.classList.toggle('on',k>=0);$('.lib-n',t).textContent=k>=0?k+1:'';});
      const ok=$('#lp-ok',s.el);ok.disabled=!picked.length;ok.textContent=picked.length>1?'Add '+picked.length+' photos':'Add photo';});};
  fill();
  $('#lp-add',s.el).onchange=async e=>{await libAddFiles([...e.target.files]);e.target.value='';fill();};
  $('#lp-ok',s.el).onclick=()=>{s.close();onPick(picked.slice());};
}

/* ---------- home page ---------- */
function startStudio(fmt,urls){
  if(!st) st=stDefaults();
  if(fmt) st.fmt=fmt;
  if(urls&&urls.length){st.photos=urls.map(url=>({kind:'img',url,crop:{x:0,y:-0.25,z:1}}));st.cur=0;st.tool='verse';}
  openStudio();
}
async function renderLibrary(){
  const el=$('#lib'); if(!el) return; const list=await libAll();
  $('#lib-count').textContent=list.length?list.length+(list.length===1?' photo':' photos'):'';
  el.innerHTML=list.length?list.map(x=>`<div class="lib-tile home" data-id="${x.id}"><img src="${esc(x.url)}" alt="${esc(x.title)}" loading="lazy">
      <button type="button" class="lib-use" data-use="${x.id}" aria-label="Make a reel with ${esc(x.title)}">${ic('play',16)}</button>
      <button type="button" class="lib-del" data-del="${x.id}" aria-label="Remove ${esc(x.title)}">${ic('close',14)}</button></div>`).join('')
    :`<div class="lib-empty">${ic('image',28)}<p>Add your best photos here once. They stay on this phone, ready for every reel.</p></div>`;
  $$('[data-use]',el).forEach(b=>b.onclick=()=>{const x=list.find(y=>String(y.id)===b.dataset.use);startStudio('reel',[x.url]);});
  $$('[data-del]',el).forEach(b=>b.onclick=async()=>{const x=list.find(y=>String(y.id)===b.dataset.del);if(!confirm('Remove this photo from Pic2Reel? It stays in your phone gallery.'))return;await libDel(x.id);renderLibrary();});
}
async function renderBrand(){
  const box=$('#brand'); if(!box) return; const b=brandSaved(), dbc=lsGet('p2r_dbc',0);
  const opts=[['pic2reel','Pic2Reel',p2rSVG(28)],...(dbc?[['dbc','Daily Bread Circle',`<canvas width="56" height="56" class="bl-dbc"></canvas>`]]:[]),['custom','My own brand',ic('user',22)],['none','No brand',ic('close',22)]];
  const mode=(b.mode==='dbc'&&!dbc)?'pic2reel':b.mode;
  box.innerHTML=`<div class="br-opts">${opts.map(([k,l,i])=>`<button type="button" class="br-opt ${mode===k?'on':''}" data-bm="${k}"><span class="br-ic">${i}</span>${l}</button>`).join('')}</div>
    ${mode==='custom'?`<div class="br-form">
      <label>Name on your posts<input type="text" id="br-name" maxlength="32" value="${esc(b.name||'')}" placeholder="e.g. Grace Daily"></label>
      <label>Your hashtag<input type="text" id="br-tag" maxlength="30" value="${esc(b.tag||'')}" placeholder="e.g. GraceDaily (no #)"></label>
      <label>Your link (optional)<input type="url" id="br-link" maxlength="120" value="${esc(b.link||'')}" placeholder="https://"></label>
      <div class="row" style="gap:10px;align-items:center"><label class="btn">${ic('image',18)} ${b.logo?'Change logo':'Add your logo'}<input type="file" id="br-logo" accept="image/*" class="hide"></label>
        ${b.logo?`<img src="${esc(b.logo)}" alt="Your logo" class="br-logo"><button type="button" class="btn" id="br-nologo">Remove</button>`:''}</div></div>`:''}
    <div class="br-prev"><canvas id="br-cv" width="540" height="300" aria-label="How your brand looks on a post"></canvas><span>How it looks at the bottom of your posts</span></div>`;
  const save=x=>{lsSet('p2r_brand',Object.assign(brandSaved(),x));};
  $$('[data-bm]',box).forEach(x=>x.onclick=()=>{save({mode:x.dataset.bm});renderBrand();});
  const cvd=$('.bl-dbc',box);if(cvd)drawLogo(cvd.getContext('2d'),0,0,56);
  const draw=async()=>{await loadBrandImg();const cv=$('#br-cv');if(!cv)return;const c=cv.getContext('2d');
    const g=c.createLinearGradient(0,0,540,300);g.addColorStop(0,'#3B4F5C');g.addColorStop(1,'#1B2229');c.fillStyle=g;c.fillRect(0,0,540,300);
    c.save();c.translate(0,-420);drawBrandMark(c,540,720);c.restore();};
  ['name','tag','link'].forEach(k=>{const i=$('#br-'+k,box);if(i)i.oninput=()=>{save({[k]:i.value});draw();};});
  const lg=$('#br-logo',box);if(lg)lg.onchange=async e=>{const f=e.target.files[0];if(!f)return;const url=await logoDataURL(f);save({logo:url});renderBrand();};
  const nl=$('#br-nologo',box);if(nl)nl.onclick=()=>{save({logo:null});renderBrand();};
  await document.fonts.load('600 18px Fraunces').catch(()=>{});draw();
}
function logoDataURL(file){return new Promise((res,rej)=>{const img=new Image();img.onload=()=>{const sc=Math.min(1,256/Math.max(img.width,img.height));
  const c=document.createElement('canvas');c.width=Math.round(img.width*sc);c.height=Math.round(img.height*sc);c.getContext('2d').drawImage(img,0,0,c.width,c.height);res(c.toDataURL('image/png'));};img.onerror=rej;img.src=URL.createObjectURL(file);});}

function bindHome(){
  $$('[data-start]').forEach(b=>b.onclick=()=>startStudio(b.dataset.start));
  $('#lib-add').onchange=async e=>{const files=[...e.target.files];e.target.value='';if(!files.length)return;toast('Adding '+files.length+(files.length>1?' photos...':' photo...'));await libAddFiles(files);renderLibrary();};
  $('#lib-reel').onclick=()=>libPicker(urls=>{if(urls.length)startStudio('reel',urls);});
  const sp=$('#hero-cv');if(sp)heroLoop(sp);
}
/* a small moving preview on the home page, drawn with the same engine */
function heroLoop(cv){
  const c=cv.getContext('2d'),W=cv.width,H=cv.height;let t0=performance.now();
  const words=['“Be still,','and know','that I am God.”'];
  const frame=now=>{if(!document.body.contains(cv))return;const t=(now-t0)/1000;
    if(!document.body.classList.contains('st-open')){
      const g=c.createLinearGradient(0,0,0,H);g.addColorStop(0,'#F7B267');g.addColorStop(0.45,'#F4845F');g.addColorStop(1,'#2B2D42');c.fillStyle=g;c.fillRect(0,0,W,H);
      c.fillStyle='rgba(255,236,190,0.9)';c.beginPath();c.arc(W*0.5,H*0.52+Math.sin(t*0.4)*6,W*0.16,0,Math.PI*2);c.fill();
      c.fillStyle='#1E2235';c.beginPath();c.moveTo(0,H*0.66);for(let x=0;x<=W;x+=8)c.lineTo(x,H*0.66+Math.sin(x/38+t*0.9)*4+Math.sin(x/17-t*1.3)*2);c.lineTo(W,H);c.lineTo(0,H);c.fill();
      c.strokeStyle='rgba(255,220,170,0.35)';c.lineWidth=2;for(let k=0;k<6;k++){const yy=H*0.7+k*14,o=Math.sin(t*1.5+k)*10;c.beginPath();c.moveTo(W*0.4+o,yy);c.lineTo(W*0.6+o,yy);c.stroke();}
      const cyc=t%7;c.textAlign='center';c.fillStyle='#fff';c.shadowColor='rgba(0,0,0,0.5)';c.shadowBlur=10;
      words.forEach((w,i)=>{const a=Math.max(0,Math.min(1,(cyc-0.4-i*0.6)/0.6))*Math.min(1,Math.max(0,(6.6-cyc)/0.5));c.globalAlpha=a;c.font=`600 ${Math.round(W*0.085)}px Fraunces, Georgia, serif`;c.fillText(w,W/2,H*0.24+i*W*0.11+(1-a)*8);});
      c.globalAlpha=Math.max(0,Math.min(1,(cyc-2.4)/0.6))*Math.min(1,Math.max(0,(6.6-cyc)/0.5));c.font=`600 ${Math.round(W*0.045)}px Inter, sans-serif`;c.fillStyle='#F2D07A';c.fillText('Psalm 46:10',W/2,H*0.24+3*W*0.11);
      c.globalAlpha=1;c.shadowBlur=0;drawP2R(c,W/2-W*0.17,H-W*0.13,W*0.07);c.font=`600 ${Math.round(W*0.05)}px Fraunces, Georgia, serif`;c.textAlign='left';c.fillStyle='#fff';c.textBaseline='middle';c.fillText('Pic2Reel',W/2-W*0.08,H-W*0.095);c.textBaseline='alphabetic';}
    requestAnimationFrame(frame);};
  requestAnimationFrame(frame);
}
/* ---------- start ---------- */
(function start(){
  const q=new URLSearchParams(location.search);
  if(q.get('brand')==='dbc'){lsSet('p2r_dbc',1);lsSet('p2r_brand',Object.assign(brandSaved(),{mode:'dbc'}));history.replaceState(null,'',location.pathname);setTimeout(()=>toast('Daily Bread Circle brand is on for this phone',4000),300);}
  bindHome();renderLibrary();renderBrand();loadBrandImg();
  const m=q.get('make');if(['reel','story','post'].includes(m))startStudio(m);
})();
