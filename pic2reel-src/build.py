import re,sys
SRC='/home/claude/daily-bread-circle/index.html'
B='/home/claude/pic2reel/build/'
src=open(SRC).read(); L=src.split('\n')
def between(a,b):
    i=src.index(a); j=src.index(b,i); return src[i:j]
style=src[src.index('<style>')+7:src.index('</style>')]
fonts=[l for l in L[:20] if 'fonts.googleapis.com/css2' in l]
# helpers taken verbatim from the main app
def fn(name):
    m=re.search(r'^(async )?function '+re.escape(name)+r'\(',src,re.M); i=m.start()
    # find end: next line starting with 'function ' / 'async function ' / 'const ' / '/*' at col 0 after i
    m2=re.compile(r'^(?:async function |function |const |let |/\*|document\.)',re.M).search(src,m.end())
    return src[i:m2.start()].rstrip()+'\n'
def line(prefix):
    for l in L:
        if l.startswith(prefix): return l+'\n'
    raise SystemExit('missing '+prefix)
helpers=''.join([
 line('const $ = '),line('const $$ = '),line('const esc = '),line('const mod = '),
 fn('ymd'),fn('dayIndex'),fn('toast'),fn('lsGet'),fn('lsSet'),
 between('const ICON = {','function avatarHTML'),
 line('const passageMem'),fn('getPassage'),fn('parseRef'),fn('sheet'),
 line('const LOGO_LOAF'),line('const LOGO_CUTS'),fn('drawLogo'),fn('shrinkImage'),
 line('const imgCache'),fn('loadImg'),fn('rr'),line('const IS_IOS'),
])
helpers=helpers.replace("check:'<path d=\"M5 12l5 5 9-10\"/>'","check:'<path d=\"M5 12l5 5 9-10\"/>',\n  play:'<path d=\"M7 5v14l12-7z\" fill=\"currentColor\"/>'")
assert 'play:' in helpers
helpers+="function drawScene(c,W,H){const g=c.createLinearGradient(0,0,0,H);g.addColorStop(0,'#1F3B39');g.addColorStop(1,'#0F1716');c.fillStyle=g;c.fillRect(0,0,W,H);}\n"
stu=src[src.index('/* =========================================================\n   12. STUDIO'):src.rindex('</script>')]
def rep(old,new,count=1):
    global stu
    n=stu.count(old)
    if n!=count: raise SystemExit(f'expected {count} got {n}: {old[:80]}')
    stu=stu.replace(old,new)
# header
rep("greet:'Good morning, Circle'","greet:'Good morning, friends'")
rep("greet:'Good afternoon, Circle'","greet:'Good afternoon, friends'")
rep("greet:'Good evening, Circle'","greet:'Good evening, friends'")
rep('12. STUDIO: clean posts, stories and reels for the official account','PIC2REEL STUDIO: clean posts, stories and reels')
# brand mark
i=stu.index('function stBrand(c,W,H){'); j=stu.index('\n}\n',i)+3
stu=stu[:i]+'function stBrand(c,W,H){drawBrandMark(c,W,H);}\n'+stu[j:]
rep("if(!list.length) list.push(stPlain());","if(!list.length) list.push(stPlain());\n  await loadBrandImg();")
# fallback photo: first one in My photos
i=stu.index('async function stFallback(){'); j=stu.index('\n',i)
stu=stu[:i]+"async function stFallback(){const l=await libAll();return l.length?{kind:'img',url:l[0].url}:null;}"+stu[j:]
# photos panel
rep('<button type="button" class="st-chip on" id="st-gal">🌄 My uploads (pick several)</button>','<button type="button" class="st-chip on" id="st-gal">🌄 My photos (pick several)</button>')
rep('<div class="st-row st-ups" id="st-ups"><span class="st-note">Your uploads</span><span class="st-note">Loading...</span></div>','<div class="st-row st-ups" id="st-ups"><span class="st-note">My photos</span><span class="st-note">Loading...</span></div>')
i=stu.index("    loadScenes().then(list=>{const l=list.filter(x=>x.status==='approved'&&x.official),el=$('#st-ups');"); j=stu.index('}).catch(()=>{});',i)+len('}).catch(()=>{});')
stu=stu[:i]+"""    libAll().then(l=>{const el=$('#st-ups');if(!el)return;
      el.innerHTML='<span class="st-note">My photos</span>'+(l.length?l.map(x=>`<button type="button" class="st-up" data-up="${x.id}" aria-label="Add ${esc(x.title)}"><img src="${esc(x.url)}" alt="" loading="lazy"><span>＋</span></button>`).join(''):'<span class="st-note">Photos you add are kept on this phone for your next reel.</span>');
      $$('[data-up]',el).forEach(b=>b.onclick=()=>{const x=l.find(y=>String(y.id)===b.dataset.up);st.photos.push({kind:'img',url:x.url,crop:{x:0,y:-0.25,z:1}});st.cur=st.photos.length-1;toast('Added');stRefresh();});
    }).catch(()=>{});"""+stu[j:]
rep("const add=async files=>{for(const f of files){const b=await shrinkImage(f,1800);st.photos.push({kind:'img',url:URL.createObjectURL(b),crop:{x:0,y:-0.25,z:1}});}st.cur=st.photos.length-1;stRefresh();};",
    "const add=async files=>{const got=await libAddFiles(files);got.forEach(x=>st.photos.push({kind:'img',url:x.url,crop:{x:0,y:-0.25,z:1}}));st.cur=st.photos.length-1;stRefresh();};")
i=stu.index("$('#st-gal').onclick=()=>openGallery(urls=>{"); j=stu.index(',{mine:true,multi:true});',i)+len(',{mine:true,multi:true});')
stu=stu[:i]+"$('#st-gal').onclick=()=>libPicker(urls=>{if(!urls.length)return;urls.forEach(url=>st.photos.push({kind:'img',url,crop:{x:0,y:-0.25,z:1}}));st.cur=st.photos.length-1;if(urls.length>1)toast(urls.length+' photos added. Your reel moves from one to the next.');stRefresh();});"+stu[j:]
# own words
rep("async function stLoadVerse(){try{","async function stLoadVerse(){if(st.own)return;try{")
rep("const pick=async r=>{st.ref=r;await stLoadVerse();stRefresh();};","const pick=async r=>{st.own=false;st.ref=r;await stLoadVerse();stRefresh();};")
rep("const stLoadVerse0=async r=>{if(r)st.ref=r;await stLoadVerse();stRefresh();};","const stLoadVerse0=async r=>{st.own=false;if(r)st.ref=r;await stLoadVerse();stRefresh();};")
rep("""<div class="st-row">${chipsHTML([['time','Time of day'],['topics','Topics ('+Object.keys(ST_TOPICS).length+')'],['books','Books (66)']],vt,'vtab')}<button type="button" class="st-chip" id="st-rand">🎲 Any verse</button></div>""",
    """<div class="st-row">${chipsHTML([['time','Time of day'],['topics','Topics ('+Object.keys(ST_TOPICS).length+')'],['books','Books (66)'],['own','✍️ My own words']],vt,'vtab')}<button type="button" class="st-chip" id="st-rand">🎲 Any verse</button></div>""")
# when the own tab is open, show the writing box instead of verse chips
rep("""    const pick=async r=>{st.own=false;""","""    if(vt==='own'){P.innerHTML=P.innerHTML.replace(/<div class="st-row" id="st-groups">[\\s\\S]*$/,'')+`<div class="own-box"><textarea id="own-t" maxlength="400" placeholder="Write a quote, a prayer or a message">${st.own?esc(st.text):''}</textarea>
        <div class="st-row" style="padding:0"><input type="text" id="own-by" class="st-in" maxlength="60" value="${st.own?esc(st.ref):''}" placeholder="Who said it (optional)"><button class="st-chip on" type="button" id="own-go">Use</button></div></div>`;
      $$('[data-vtab]',P).forEach(b=>b.onclick=()=>{st.vtab=b.dataset.vtab;stPanel();});
      $('#st-rand').onclick=()=>{st.vtab='time';st.own=false;stPanel();};
      $('#own-go').onclick=()=>{const t=$('#own-t').value.trim();if(!t)return toast('Write your words first');st.own=true;st.text=t;st.ref=$('#own-by').value.trim();st.emph=[];if((st.emode||'auto')==='auto')stAutoEmph();stRefresh();toast('Your words are on');};
      return;}
    const pick=async r=>{st.own=false;""")
rep("function stHookText(){if(st.hook&&st.hook.text&&st.hook.text.trim())return st.hook.text.trim();",
    "function stHookText(){if(st.hook&&st.hook.text&&st.hook.text.trim())return st.hook.text.trim();if(st.own)return 'Read this slowly';")
# SEO and captions: use the chosen brand
rep("function stSEO(){\n  const topic=stTopicOf(),","function stSEO(){\n  const B=brandInfo(),bt=B.tag||'';\n  if(st.own){const u=a=>[...new Set(a.filter(Boolean))].map(x=>'#'+x);return {topic:'Quote',book:'',keywords:`Inspirational quote${st.ref?' by '+st.ref:''} · words of hope and faith${B.name?' from '+B.name:''}`,\n    instagram:u([bt,'Quotes','Inspiration','QuoteOfTheDay','Motivation','Faith']).slice(0,5),tiktok:u([bt,'Quotes','Motivation','Inspiration','FYP','Faith']).slice(0,5),\n    youtube:u(['Shorts','Quotes','Inspiration',bt,'Motivation']),ytTitle:`${(st.text.split(/\\s+/).slice(0,8).join(' '))}${st.ref?' | '+st.ref:''} #Shorts`.slice(0,100)};}\n  const topic=stTopicOf(),")
rep("keywords:`Bible verse about ${what} · ${st.ref} · daily Bible verse and Christian devotional from Daily Bread Circle`,","keywords:`Bible verse about ${what} · ${st.ref} · daily Bible verse and Christian devotional${B.name&&!B.noFrom?' from '+B.name:''}`,")
rep("instagram:uniq(['DailyBreadCircle',tt[0],'BibleVerse',timeTag,big]).slice(0,5),","instagram:uniq([bt,tt[0],'BibleVerse',timeTag,big,tt[1]]).slice(0,5),")
rep("tiktok:uniq(['DailyBreadCircle','BibleVerse','ChristianTok',tt[0],timeTag]).slice(0,5),","tiktok:uniq([bt,'BibleVerse','ChristianTok',tt[0],timeTag,big]).slice(0,5),")
rep("youtube:uniq(['Shorts','BibleVerse',tt[0],'DailyBreadCircle','Jesus',big2]),","youtube:uniq(['Shorts','BibleVerse',tt[0],bt,'Jesus',big2]),")
rep("Bible Verse 🙏 ${st.ref} | Daily Bread Circle #Shorts`};","Bible Verse 🙏 ${st.ref}${B.name?' | '+B.name:''} #Shorts`};")
i=stu.index('function stCaption(app){'); j=stu.index('\n}\n',i)+3
stu=stu[:i]+r'''function stCaption(app){
  const S0=ST_SLOTS[st.slot], B=brandInfo(), S=Object.assign({},S0,{greet:B.logo==='dbc'?S0.greet.replace('friends','Circle'):S0.greet}), wk=st.own?null:stWeek(), seo=stSEO(), wkLine=wk?`Week of ${wk.topic} · Day ${(new Date().getDay()+6)%7+1}\n\n`:'';
  const verse=`“${st.text}”`+(st.ref?`\n${st.ref}`:'');
  const lnk=B.link?`${B.cta?B.cta+': ':''}${B.link}\n\n`:(B.cta?B.cta+'.\n\n':'');
  if(app==='youtube-title') return seo.ytTitle.length<=100?seo.ytTitle:`${st.ref||'Daily word'} 🙏${B.name?' '+B.name:''} #Shorts`.slice(0,100);
  if(app==='youtube') return `${seo.youtube.slice(0,3).join(' ')}\n\n${seo.keywords}.\n\n${verse}\n\n${wkLine}${S.q} Tell us in the comments 👇\n\n${lnk}${seo.youtube.slice(3).join(' ')}`.trim();
  if(app==='tiktok') return `${seo.keywords} ${S.emoji}\n\n${verse}\n\n${S.q} 👇\n\n${seo.tiktok.join(' ')}`;
  if(app==='whatsapp') return `${S.greet} ${S.emoji}\n\n${verse}\n\n${wkLine}${B.wa?(B.wa+(B.link?': '+B.link:'')):(B.link||'')}`.trim();
  if(app==='tags') return seo.instagram.join(' ');
  return `${S.greet} ${S.emoji}\n\n${verse}\n\n${wkLine}${S.q} Tell us below 👇\n\n${seo.keywords}.${B.ig?' '+B.ig:''}\n\n${seo.instagram.join(' ')}`;
}
'''+stu[j:]
# file names and share screen
rep("nm=`daily-bread-circle-${st.slot}-${f}-${ymd()}.jpg`","nm=`pic2reel-${st.slot}-${f}-${ymd()}.jpg`")
rep("name:`daily-bread-circle-${st.slot}-${ymd()}.${r.ext}`","name:`pic2reel-${st.slot}-${ymd()}.${r.ext}`")
rep("name:`daily-bread-circle-${st.slot}-${st.fmt}-${ymd()}.jpg`","name:`pic2reel-${st.slot}-${st.fmt}-${ymd()}.jpg`")
rep('''\n        <button type="button" class="sh-app" data-app="community"><span style="background:#B9782E">${ic('people',22)}</span>Community</button></div>''','</div>')
rep("    if(app==='community'){return stPostCommunity(out);}\n","")
i=stu.index('async function stPostCommunity(out){'); j=stu.index('\n}\n',i)+3
stu=stu[:i]+stu[j:]
rep("function closeStudio(){stStopListen();stStopPreview();$('#studio')?.remove();document.body.classList.remove('st-open');}",
    "function closeStudio(){stStopListen();stStopPreview();$('#studio')?.remove();document.body.classList.remove('st-open');renderLibrary();}")
for bad in ['loadScenes','openGallery','state.','api.','Daily Bread Circle','DailyBreadCircle']:
    if bad in stu: print('WARNING still has',bad,[m.start() for m in re.finditer(re.escape(bad),stu)][:5])
logo='<svg width="36" height="36" viewBox="0 0 48 48" aria-hidden="true"><defs><linearGradient id="p2rh" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FF6B5B"/><stop offset="1" stop-color="#E9B949"/></linearGradient></defs><rect width="48" height="48" rx="12" fill="url(#p2rh)"/><rect x="10" y="13" width="28" height="22" rx="5" fill="none" stroke="#fff" stroke-width="2.8"/><path d="M21 18.5v11l9.5-5.5z" fill="#fff"/></svg>'
home=open(B+'home.html').read().replace('__LOGO__',logo)
head=f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="theme-color" content="#100E0B">
<title>Pic2Reel: Turn a Photo into a Bible Verse Reel with Music (Free)</title>
<meta name="description" content="Pic2Reel turns any photo into a Reel, YouTube Short, TikTok or Instagram post with a Bible verse, moving effects and music. Free, no sign up, made on your phone.">
<meta name="keywords" content="photo to reel, picture to reel, bible verse reel maker, photo to video with music, scripture video maker, instagram reel maker, youtube shorts maker, verse of the day video">
<link rel="canonical" href="https://dailybreadcircle.pages.dev/pic2reel/">
<meta property="og:type" content="website">
<meta property="og:title" content="Pic2Reel: Turn a photo into a Bible verse reel">
<meta property="og:description" content="Free photo to reel maker with Bible verses, moving effects and music. Made on your phone in a minute.">
<meta property="og:url" content="https://dailybreadcircle.pages.dev/pic2reel/">
<meta property="og:image" content="https://dailybreadcircle.pages.dev/pic2reel/og.jpg">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" type="image/svg+xml" href="icon.svg">
<link rel="apple-touch-icon" href="icon-192.png">
<link rel="manifest" href="manifest.webmanifest">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="Pic2Reel">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
{chr(10).join(fonts)}
<script type="application/ld+json">{{"@context":"https://schema.org","@type":"WebApplication","name":"Pic2Reel","url":"https://dailybreadcircle.pages.dev/pic2reel/","applicationCategory":"MultimediaApplication","operatingSystem":"Any","offers":{{"@type":"Offer","price":"0","priceCurrency":"USD"}},"description":"Turn any photo into a reel, short or post with a Bible verse, moving effects and music."}}</script>
<style>{style}
{open(B+'home.css').read()}</style>
</head>
<body>
'''
out=head+home+'\n<script>\n/* Pic2Reel. Made from the Daily Bread Circle Studio. Everything runs on the phone. */\n'+helpers+'\n'+stu+'\n'+open(B+'app.js').read()+'\n</script>\n</body>\n</html>\n'
open(sys.argv[1],'w').write(out)
print('ok',len(out))
