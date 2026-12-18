'use strict';
const el=id=>document.getElementById(id);
function element(tag,text,cls){
  const x=document.createElement(tag);
  if(text!=null)x.textContent=text;
  if(cls)x.className=cls;
  return x;
}
function button(label,action,cls='',disabled=false){
  const b=element('button',label,cls);b.type='button';b.disabled=disabled;b.onclick=action;return b;
}
function image(asset){
  const pic=element('img');pic.src=asset+'.webp';pic.alt='';return pic;
}
let notice;
function toast(text){
  el('toast').textContent=text;el('toast').hidden=false;clearTimeout(notice);
  notice=setTimeout(()=>el('toast').hidden=true,3000);
}
function ask(title,actions){
  el('dialogTitle').textContent=title;el('dialog').hidden=false;
  const hide=()=>el('dialog').hidden=true;
  el('choices').replaceChildren(...actions.map(([label,fn])=>button(label,()=>{hide();fn()},'wide')),
    button('Vazgeç',hide,'wide soft'));
}
function paletteButton(t,value,label,cls='soft wide',disabled=false){
  return button(label,()=>command(t,value),cls,disabled);
}
let view=null,until=0,awardSerial=null,seenLog='',phaseKey='',lastGrid='';
const nameOf=id=>view.players.find(p=>p.id===id)?.name||'Oyuncu';
function clock(){
  if(!view)return;
  el('clock').textContent=until?Math.max(0,Math.ceil((until-Date.now())/1000))+' sn':view.players.length+' / '+(modes[view.mode][3]||6);
}
setInterval(clock,250);
const colors=['#222047','#f23569','#ff9622','#0bbd8e','#2583ef','#784ad4','#ffffff'];
let pen=0,curve=null,frame=0,pendingPoint=null,boardCache=[];
function paint(line){
  const c=el('board');if(!c)return;
  const ctx=c.getContext('2d');
  const [x,y,u,v,color,size]=line;
  ctx.beginPath();ctx.lineWidth=size;ctx.lineCap='round';ctx.strokeStyle=colors[color];
  ctx.moveTo(x*c.width/1000,y*c.height/1000);ctx.lineTo(u*c.width/1000,v*c.height/1000);ctx.stroke();
}
function receiveStroke(line){
  if(line===null){boardCache=[];el('board')?.getContext('2d').clearRect(0,0,725,500);return}
  if(!Array.isArray(line)||line.length!==6||!line.every(Number.isFinite)||boardCache.length>2200)return;
  boardCache.push(line);paint(line);
}
function drawBoard(box,artist){
  const c=element('canvas',null,artist?'artist':'');c.id='board';c.width=725;c.height=500;box.append(c);
  if(!artist)return;
  const point=e=>{
    const r=c.getBoundingClientRect(),coord=v=>Math.max(0,Math.min(1000,Math.round(v*1000)));
    return [coord((e.clientX-r.left)/r.width),coord((e.clientY-r.top)/r.height)];
  };
  const emit=()=>{
    if(frame)cancelAnimationFrame(frame);
    frame=0;
    if(!curve||!pendingPoint)return;
    command('line',[...curve,...pendingPoint,pen,pen===6?18:6]);
    curve=pendingPoint;pendingPoint=null;
  };
  c.onpointerdown=e=>{
    if(!e.isPrimary)return;
    c.setPointerCapture(e.pointerId);curve=point(e);pendingPoint=curve;emit();
  };
  c.onpointermove=e=>{
    if(!curve||!e.isPrimary)return;
    pendingPoint=point(e);if(!frame)frame=requestAnimationFrame(emit);
  };
  c.onpointerup=c.onpointercancel=()=>{emit();curve=null};
  const bar=element('div',null,'swatches');
  colors.forEach((color,i)=>{
    const b=button('',()=>{
      pen=i;for(const node of bar.children)node.classList.toggle('picked',node===b);
    },'swatch'+(i===pen?' picked':''));
    b.style.background=color;b.ariaLabel=['Lacivert','Kırmızı','Turuncu','Yeşil','Mavi','Mor','Silgi'][i];
    bar.append(b);
  });
  bar.append(paletteButton('clear',null,'Sil','soft'));box.append(bar);
}
function showMembers(s){
  const members=el('members');members.replaceChildren();
  for(const p of s.players){
    const mine=p.id===me;
    const actions=mine||p.bot?[]:[[muted.has(p.id)?'Sesini aç':'Sadece bende sustur',()=>muteMember(p.id)]];
    if(p.bot&&owner&&!s.active&&!practice)actions.push(['Botu kaldır',()=>command('removeBot',p.id)]);
    if(!mine&&!p.bot&&owner)actions.push(['Masadan çıkar',()=>remove(p.id)]);
    const seat=button('',()=>mine?toggleMic():actions.length?ask(p.name,actions):null,'seat'+(p.mic?' on':'')+
      (s.host===p.id?' owner':'')+(s.turn===p.id&&['draw','song','clue','board'].includes(s.phase)?' current':''));
    const face=element('div',null,'face');
    if(p.avatar===0)face.append(image('penguin'));else face.textContent=['','🦊','🐳','🐼'][p.avatar]||'★';
    face.append(element('span',muted.has(p.id)?'×':p.mic?'▮ı▮':'–','flag'));
    seat.dataset.player=p.id;
    seat.append(face,element('span',(s.teams?(s.players.indexOf(p)%2?'B · ':'A · '):'')+(mine?'Sen':p.name),'nick'),
      element('small',s.active||s.phase==='result'?p.score+' puan':p.ready?'Hazır':'Bekliyor'));
    members.append(seat);
  }
  if(!s.active&&!practice)for(let i=s.players.length;i<(modes[s.mode][3]||6);i++){
    const seat=button('',shareInvite,'seat empty');
    seat.append(element('div','+','face'),element('span','Davet et','nick'));members.append(seat);
  }
}
function render(state){
  if(!state?.players||!Array.isArray(state.players)||state.players.length>6||!state.players.some(p=>p.id===me))return;
  view=state;
  const s=state,player=s.players.find(p=>p.id===me);
  if(awardSerial===null)awardSerial=s.serial;
  if(s.serial>awardSerial && s.phase==='result'){awardSerial=s.serial;Baylo.award(s.mode)}
  const key=s.phase+'-'+s.n;
  const changed=key!==phaseKey;
  if(changed){
    phaseKey=key;boardCache=[];curve=null;pendingPoint=null;
    if(s.phase!=='board'||!document.body.classList.contains('playing-board'))el('main').scrollTop=0;
    if(s.phase==='draw')el('text').value='';
  }
  until=s.remaining>0?Date.now()+s.remaining:0;clock();
  el('session').hidden=false;el('joining').hidden=true;el('controls').hidden=false;
  el('share').hidden=s.active||practice;el('invite').hidden=s.active||practice;
  el('title').textContent=s.title;
  el('status').textContent=practice?'Çevrimdışı · Botlarla oyun':s.players.filter(p=>!p.bot).length+' kişi  ·  '+(owner?'Masa sahibi':'Davetli');
  el('game').textContent=modes[s.mode][0];
  document.body.classList.toggle('compact',s.active);
  document.body.classList.toggle('playing-board',s.phase==='board');
  showMembers(s);
  const chatId=JSON.stringify(s.log);
  if(seenLog!==chatId){
    seenLog=chatId;
    const messages=el('messages');messages.replaceChildren();
    for(const item of s.log){
      const line=element('div');line.append(element('b',item.name),document.createTextNode(item.text));messages.append(line);
    }
    messages.scrollTop=messages.scrollHeight;
    if(s.log.length&&s.phase==='draw')toast(s.log.at(-1).name+' · '+s.log.at(-1).text);
  }
  el('text').placeholder=s.phase==='draw'&&s.turn!==me?'Tahminini yaz':'Mesaj yaz';
  el('text').disabled=s.phase==='draw'&&(s.answered||s.turn===me);
  const box=el('play');const tools=el('tools');tools.replaceChildren();
  if(s.active&&owner&&s.phase!=='board')tools.append(button('Turu bitir',()=>ask('Turu iptal et?',[['Masaya dön',()=>command('reset')]]),'soft wide'));
  if(s.phase==='draw'&&!changed&&el('board')){
    el('drawcount').textContent=s.answerCount+' doğru tahmin';return;
  }
  if(s.phase==='board'){
    BoardUI.draw(s,box,changed);return;
  }
  BoardUI.reset();
  box.replaceChildren();
  const note=text=>box.append(element('p',text));
  const hero=(title,value)=>{
    const x=element('div',null,'hero');x.append(element('small',title),element('b',value));box.append(x);
  };
  if(!s.active){
    if(s.phase==='result'){
      box.append(element('div',s.result,'result'));
      [...s.players].sort((a,b)=>b.score-a.score).forEach((p,i)=>{
        const r=element('div',null,'stand');r.append(element('span',(i+1)+'. '+p.name),element('span',p.score+' puan'));box.append(r);
      });
      if(owner)box.append(paletteButton('reset',null,practice?'Masa ayarları':'Oyun değiştir'));
    } else {
      note(modes[s.mode][2]);
      const menu=element('div',null,'menu');
      for(const [mode,[title,min,,max]] of Object.entries(modes)){
        if(practice&&mode!==s.mode)continue;
        const b=button('',()=>owner?command('mode',null,{mode}):toast('Oyunu masa sahibi seçer.'),
          'choice'+(s.mode===mode?' chosen':''));
        b.dataset.mode=mode;b.ariaLabel=title;
        b.append(mode==='draw'?element('span','🎨','brush'):image(mode),element('small',min+(mode==='cards'||max===min?' kişi':'–'+(max||6)+' kişi')));
        if(mode==='draw')b.insertBefore(element('span',title),b.lastChild);
        menu.append(b);
      }
      if(!practice)box.append(menu);
    }
    if(BoardGames.has(s.mode))BoardUI.lobby(s,box);
    if(owner){
      const missing=modes[s.mode][1]-s.players.length;
      const label=s.players.length>(modes[s.mode][3]||6)?'En fazla '+modes[s.mode][3]+' oyuncu':missing>0?missing+' kişi daha gerekli':s.mode==='cards'&&s.players.length>4?'Batak için 4 kişi gerekli':
        s.canStart?'Oyunu başlat':'Oyuncular hazırlanıyor';
      box.append(paletteButton('start',null,label,'wide',!s.canStart));
    } else box.append(paletteButton('ready',null,player.ready?'Hazırım ✓':'Hazırım','wide'));
    return;
  }
  const mine=s.turn===me;
  if(s.phase==='between'){
    hero('Bir sonraki tur başlıyor',s.result);return;
  }
  if(s.phase==='draw'){
    note(mine?'Çizeceğin kelime  ·  '+s.word:s.answered?'Doğru bildin!':nameOf(s.turn)+' çiziyor  ·  '+s.length+' harf');
    drawBoard(box,mine);
    const count=element('p',s.answerCount+' doğru tahmin');count.id='drawcount';box.append(count);
    if(mine)box.append(paletteButton('pass',null,'Çizimi bitir'));
  }
  if(s.phase==='clue'||s.phase==='vote'){
    const secret=button('Kelimeyi görmek için basılı tut',()=>{},'soft wide');
    secret.onpointerdown=e=>{secret.setPointerCapture(e.pointerId);secret.textContent=s.word};
    secret.onpointerup=secret.onpointercancel=secret.onlostpointercapture=()=>secret.textContent='Kelimeyi görmek için basılı tut';
    secret.oncontextmenu=e=>e.preventDefault();box.append(secret);
    if(s.phase==='clue'){
      hero('İpucu '+(s.round+1)+' / '+s.players.length, mine?'Sıra sende':nameOf(s.turn)+' anlatıyor');
      note('Kelimeyi söylemeden bir ipucu ver. Bir oyuncunun kelimesi farklı.');
      if(mine)box.append(paletteButton('pass',null,'Sırayı devret','wide'));
    }else{
      note((s.answered?'Oyun kaydedildi.':'Köstebek kim?')+'  ·  '+s.answerCount+'/'+s.players.length+' oy');
      if(!s.answered)for(const p of s.players)if(p.id!==me)box.append(paletteButton('vote',p.id,p.name));
    }
  }
  if(s.phase==='single'){
    note((s.round+1)+'/6 · '+(s.answered?'Diğer oyuncuları bekle':'Farklı olan simgeyi ilk sen bul!'));
    const grid=element('div',null,'grid symbol');
    grid.style.gridTemplateColumns='repeat('+Math.sqrt(s.grid.length)+',1fr)';
    s.grid.forEach((symbol,i)=>grid.append(paletteButton('guess',i,symbol,'',s.answered)));box.append(grid);
  }
  if(s.phase==='song'||s.phase==='rate'){
    hero(mine?'Sahne senin':nameOf(s.turn)+' sahnede',s.word);
    if(s.phase==='song'){
      note('Bu kelimeyi içeren bir şarkı söyle. Mikrofonu açmayı unutma!');
      if(mine)box.append(paletteButton('pass',null,'Oylamayı aç','wide'));
    }else{
      note('Puanlama  ·  '+s.answerCount+'/'+(s.players.length-1)+' oy');
      if(!mine&&!s.answered){
        const bar=element('div',null,'deck');for(let i=1;i<=5;i++)bar.append(paletteButton('rate',i,i+'★',''));
        box.append(bar);
      }
    }
  }
  if(s.phase==='bingo'){
    hero('Son toplar',s.drawn.slice(-5).join(' · ')||'Başlıyor');
    note('Çıkan sayıları işaretle. Bir sırayı tamamlayan kazanır.');
    const grid=element('div',null,'grid');
    for(const n of s.board.tiles)grid.append(paletteButton('mark',n,n,s.board.marked.includes(n)?'hit':s.drawn.includes(n)?'match':''));
    box.append(grid);
  }
  if(['bid','cards','take'].includes(s.phase)){
    const my=s.players.indexOf(player);
    note('Koz ♠  ·  '+(s.phase==='bid'?'Kaç el alırsın?':'El '+(s.round+1)+'/13  ·  '+s.wins[my]+'/'+s.bids[my]+' aldın'));
    if(s.phase==='bid'){
      if(s.answered)note('Hedefin '+s.bids[my]+' el. Diğer oyuncular bekleniyor.');
      else {
        const bar=element('div',null,'grid');
        for(let i=1;i<=13;i++)bar.append(paletteButton('bid',i,i,''));box.append(bar);
      }
    }else{
      const pile=element('div',null,'pile');
      if(!s.trick.length)pile.textContent='İlk kart bekleniyor';
      for(const card of s.trick)pile.append(element('b',cardName(card),[1,2].includes(suit(card))?'red':''));
      box.append(pile);
      note((s.phase==='take'?'Eli alan  ·  ':'Sıra  ·  ')+s.players[s.next].name);
    }
    const deckBox=element('div',null,'deck');
    for(const c of s.hand)deckBox.append(paletteButton('card',c,cardName(c),[1,2].includes(suit(c))?'red':'',!s.legal.includes(c)));
    box.append(deckBox);
  }
}
