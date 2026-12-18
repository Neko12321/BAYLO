'use strict';
const config=JSON.parse(Baylo.config());
const owner=!config.code;
const practice=owner&&config.practice==='1'&&BoardGames.has(config.game);
if(practice)document.body.classList.add('practice');
const alphabet='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function randomToken(n){
  return [...crypto.getRandomValues(new Uint8Array(n))].map(v=>alphabet[v%32]).join('');
}
const code=config.code||randomToken(12);
const meInfo={name:clean(config.name,20),avatar:Number(config.avatar)};
const links=new Map(),requests=new Map(),outgoing=new Map(),incoming=new Map(),muted=new Set(),kicked=new Set();
let peer,me,table,uplink,stream=null,sessionKey=owner?randomToken(22):null,silent=false,closed=false,enterTimer;
let micWait=false,recordIntent=0,heartbeat=Date.now(),lastChat=0;
el('code').textContent=code.match(/.{1,4}/g).join(' ');
el('copy').onclick=()=>{Baylo.copy(code);toast('Kod kopyalandı')};
function shareInvite(){if(!practice)Baylo.share(code)}
el('share').onclick=shareInvite;
el('exit').onclick=()=>practice?ask('Antrenmandan ayrıl?',[[ 'Oyundan çık',()=>{stopParty();Baylo.leave()} ]]):view?ask(owner?'Masa herkes için kapansın mı?':'Sohbetten ayrıl?',[
  [owner?'Masayı kapat':'Ayrıl',()=>{stopParty();Baylo.leave()}]]):Baylo.leave();
el('again').onclick=()=>location.reload();
el('chat').onsubmit=e=>{
  e.preventDefault();
  const field=el('text');
  if(!field.disabled && field.value.trim()){
    command('chat',null,{text:field.value});field.value='';
  }
};
for(const em of document.querySelectorAll('[data-emote]'))em.onclick=()=>command('chat',null,{text:em.dataset.emote});
el('mic').onclick=toggleMic;
el('sound').onclick=()=>{
  silent=!silent;
  el('sound').textContent=silent?'🔇':'🔊';
  for(const [id,v] of incoming){v.audio.muted=silent||muted.has(id);if(!v.audio.muted)v.audio.play().catch(()=>{});}
};
function muteMember(id){
  if(muted.has(id))muted.delete(id);else muted.add(id);
  const entry=incoming.get(id);if(entry)entry.audio.muted=muted.has(id)||silent;
  showMembers(view);
}
function transmit(link,data){
  if(!link?.open)return;
  try{link.send(data)}catch{link.close()}
}
function stopParty(){
  if(closed)return;
  closed=true;clearTimeout(enterTimer);
  muteForBackground();
  for(const id of [...incoming.keys()])endIncoming(id);
  peer?.destroy();
}
function fail(reason){
  if(closed)return;
  stopParty();
  el('session').hidden=true;el('controls').hidden=true;el('share').hidden=true;
  el('dialog').hidden=true;el('joining').hidden=false;
  el('status').textContent='Bağlantı kapalı';
  document.querySelector('.orbit').hidden=true;
  el('loading').textContent=reason;
  el('explain').textContent='Kodu ve internet bağlantını kontrol et. Masa sahibi çıkınca davet kodu kapanır.';
  el('again').hidden=false;
}
function applyState(s){
  clearTimeout(enterTimer);heartbeat=Date.now();
  render(s);syncMedia();
}
function broadcast(){
  if(closed)return;
  applyState(table.view(me));
  for(const [id,c] of links)transmit(c,{t:'state',s:table.view(id),key:sessionKey});
}
function hostEvent(id,event){
  if(closed)return;
  if(!table?.act(id,event)){
    if(event?.t==='tile'){
      const msg='Bu hamle geçersiz. Aldığın taşı kullan veya geri ver.';
      if(id===me)toast(msg);else transmit(links.get(id),{t:'notice',msg});
    }
    return;
  }
  if(event.t==='line'||event.t==='clear'){
    const points=event.t==='clear'?null:event.value;
    receiveStroke(points);
    for(const c of links.values())transmit(c,{t:'stroke',value:points,n:table.nonce});
  }else broadcast();
}
function command(t,value,extra={}){
  if(!view||closed)return;
  if(t==='chat'){
    if(Date.now()-lastChat<450)return;
    lastChat=Date.now();
  }
  const event={t,value,n:view.n,...extra};
  if(owner)hostEvent(me,event);else transmit(uplink,event);
}
function remove(id){
  const c=links.get(id);
  if(!c)return;
  links.delete(id);kicked.add(id);table.drop(id);
  transmit(c,{t:'no',msg:'Masa sahibi seni çıkardı.'});
  setTimeout(()=>c.close(),250);
  broadcast();
}
function showRequests(){
  el('requests').replaceChildren();
  for(const [id,r] of requests){
    const row=element('div');
    row.append(element('span',r.name+' katılmak istiyor'),
      button('Kabul et',()=>{
        if(table.active||table.players.length>=(modes[table.mode][3]||6)||!r.c.open||!table.add({id,name:r.name,avatar:r.avatar})){
          deny(r.c,'Masa dolu veya oyun başladı.');return;
        }
        links.set(id,r.c);requests.delete(id);
        showRequests();broadcast();
      }),button('Reddet',()=>deny(r.c,'Davet kabul edilmedi.'),'white'));
    el('requests').append(row);
  }
}
function deny(c,msg){
  if(requests.get(c.peer)?.c===c)requests.delete(c.peer);
  transmit(c,{t:'no',msg});showRequests();setTimeout(()=>c.close(),250);
}
function hostLink(c){
  if(!owner||!table||closed||c.serialization!=='json'||links.has(c.peer)||requests.has(c.peer)||kicked.has(c.peer)){
    c.close();return;
  }
  const id=c.peer;
  let period=Date.now(),events=0,chatAt=0,seen=Date.now();
  const guard=setInterval(()=>{
    if(closed||!c.open||Date.now()-seen>24000){clearInterval(guard);c.close()}
    else transmit(c,{t:'ping'});
  },7000);
  const expiry=setTimeout(()=>{
    if(links.get(id)!==c)deny(c,'Katılım isteği zaman aşımına uğradı.');
  },50000);
  c.on('data',e=>{
    if(!e||typeof e!=='object'||closed)return;
    seen=Date.now();
    if(seen-period>=1000){events=0;period=seen}
    if(++events>130)return;
    if(e.t==='pong')return;
    if(links.get(id)===c){
      if(e.t==='chat'){
        if(seen-chatAt<400)return;
        chatAt=seen;
      }
      hostEvent(id,e);return;
    }
    if(e.t!=='hello'||e.code!==code||requests.has(id)||links.has(id)||requests.size>=8||table.active||table.players.length>=(modes[table.mode][3]||6)){
      deny(c,'Bu masaya şu anda katılamazsın.');return;
    }
    requests.set(id,{c,name:clean(e.name,20)||'Oyuncu',avatar:e.avatar});
    transmit(c,{t:'wait'});showRequests();
  });
  c.on('close',()=>{
    clearTimeout(expiry);clearInterval(guard);
    if(requests.get(id)?.c===c){requests.delete(id);showRequests()}
    if(links.get(id)===c){links.delete(id);table.drop(id);broadcast()}
  });
  c.on('error',()=>c.close());
}
function join(host){
  uplink=peer.connect(host,{reliable:true,serialization:'json'});
  if(!uplink)return fail('Masa bulunamadı');
  uplink.on('open',()=>transmit(uplink,{t:'hello',code,...meInfo}));
  uplink.on('data',e=>{
    if(!e||closed)return;
    heartbeat=Date.now();
    if(e.t==='ping'){transmit(uplink,{t:'pong'});return}
    if(e.t==='wait'){
      el('loading').textContent='Masa sahibinin onayı bekleniyor';
      clearTimeout(enterTimer);
      enterTimer=setTimeout(()=>fail('Yanıt gelmedi'),55000);return;
    }
    if(e.t==='notice'){toast(clean(e.msg,90));return}
    if(e.t==='no')return fail(clean(e.msg,80));
    if(e.t==='state'&&e.s?.host===host&&typeof e.key==='string'){
      sessionKey=e.key;applyState(e.s);return;
    }
    if(e.t==='stroke'&&e.n===view?.n)receiveStroke(e.value);
  });
  uplink.on('close',()=>fail('Masa bağlantısı kapandı'));
  uplink.on('error',()=>fail('Masaya bağlanılamadı'));
}
function endIncoming(id){
  const v=incoming.get(id);if(!v)return;
  incoming.delete(id);v.audio.pause();v.audio.srcObject=null;v.audio.remove();v.call.close();
}
function endOutgoing(id){
  const call=outgoing.get(id);
  if(call){outgoing.delete(id);call.close()}
}
function receiveCall(call,attempt=0){
  const id=call.peer;
  if(!closed&&attempt<8&&!view?.players.find(p=>p.id===id&&p.mic)){
    setTimeout(()=>receiveCall(call,attempt+1),160);return;
  }
  if(closed||!sessionKey||call.metadata?.room!==sessionKey||!view?.players.find(p=>p.id===id&&p.mic)){
    call.close();return;
  }
  endIncoming(id);
  const audio=document.createElement('audio');
  audio.autoplay=true;audio.muted=silent||muted.has(id);document.body.append(audio);
  incoming.set(id,{call,audio});
  call.on('stream',remote=>{
    if(incoming.get(id)?.call!==call)return;
    audio.srcObject=remote;
    audio.play().catch(()=>toast('Sesi açmak için hoparlöre dokun.'));
  });
  const dispose=()=>{if(incoming.get(id)?.call===call)endIncoming(id)};
  call.on('close',dispose);call.on('error',dispose);
  call.answer();
}
function syncMedia(){
  if(!view||closed)return;
  const ids=view.players.filter(p=>p.id!==me&&!p.bot).map(p=>p.id);
  for(const id of outgoing.keys())if(!stream||!ids.includes(id))endOutgoing(id);
  for(const id of incoming.keys())if(!view.players.some(p=>p.id===id&&p.mic))endIncoming(id);
  if(!stream||!view.players.find(p=>p.id===me)?.mic)return;
  for(const id of ids){
    if(outgoing.has(id))continue;
    const call=peer.call(id,stream,{metadata:{room:sessionKey}});
    if(!call)continue;
    outgoing.set(id,call);
    const dispose=()=>{if(outgoing.get(id)===call)outgoing.delete(id)};
    call.on('close',dispose);call.on('error',dispose);
  }
}
function muteForBackground(){
  recordIntent++;
  if(!stream)return;
  const live=stream;stream=null;
  for(const track of live.getTracks())track.stop();
  for(const id of [...outgoing.keys()])endOutgoing(id);
  el('mic').classList.add('mute');el('mic').textContent='Mikrofonu aç';
  command('mic',null,{on:false});
}
async function toggleMic(){
  if(practice)return;
  if(stream)return muteForBackground();
  if(micWait||closed||!view)return;
  const request=++recordIntent;
  micWait=true;
  try{
    const audio=await navigator.mediaDevices.getUserMedia({video:false,
      audio:{echoCancellation:true,noiseSuppression:true,autoGainControl:true}});
    if(closed||recordIntent!==request||document.hidden){
      for(const t of audio.getTracks())t.stop();
      return;
    }
    stream=audio;
    stream.getAudioTracks()[0].onended=muteForBackground;
    el('mic').classList.remove('mute');el('mic').textContent='Mikrofonu kapat';
    command('mic',null,{on:true});syncMedia();
  }catch{
    toast('Mikrofon açılamadı. İzinleri kontrol et. Dinlemeye devam edebilirsin.');
  }finally{micWait=false}
}
document.addEventListener('visibilitychange',()=>{if(document.hidden)muteForBackground()});
window.addEventListener('pagehide',stopParty);
setInterval(()=>{
  if(closed)return;
  if(table?.tick())broadcast();
  if(!owner&&view&&Date.now()-heartbeat>30000)fail('Bağlantı kesildi');
},200);
setInterval(async()=>{
  if(closed||!view)return;
  syncMedia();
  const calls=[...incoming.entries()].map(([id,v])=>[id,v.call]);
  if(outgoing.size)calls.push([me,[...outgoing.values()][0]]);
  const speaking=new Set();
  await Promise.all(calls.map(async ([id,c])=>{
    try{
      const stats=await c.peerConnection.getStats();
      stats.forEach(item=>{if(item.audioLevel>.03) speaking.add(id)});
    }catch{}
  }));
  for(const seat of document.querySelectorAll('[data-player]'))seat.classList.toggle('speaking',speaking.has(seat.dataset.player));
},600);
async function boot(){
  if(practice){
    me='host';table=new Table({id:me,...meInfo},config.title,config.game);
    while(BoardGames.addBot(table)){}
    table.begin();broadcast();return;
  }
  if(!window.Peer||!window.RTCPeerConnection||!crypto.subtle)throw Error('unsupported');
  const hash=await crypto.subtle.digest('SHA-256',new TextEncoder().encode('baylo-v1:'+code));
  const host='byh'+[...new Uint8Array(hash)].slice(0,16).map(b=>b.toString(16).padStart(2,'0')).join('');
  me=owner?host:'byg'+randomToken(24);
  peer=new Peer(me,{secure:true,debug:0});
  enterTimer=setTimeout(()=>fail('Bağlantı zaman aşımına uğradı'),24000);
  peer.on('error',error=>{
    if(closed)return;
    if(!view)fail(error.type==='peer-unavailable'?'Masa bulunamadı':'Bağlantı kurulamadı');
    else if(peer.destroyed)fail('Bağlantı kapandı');
    else if(error.type==='peer-unavailable')toast('Bir oyuncuya ulaşılamadı.');
  });
  peer.on('open',()=>{
    if(view||closed)return;
    if(owner){table=new Table({id:me,...meInfo},config.title,config.game);broadcast()}
    else join(host);
  });
  peer.on('connection',hostLink);
  peer.on('call',receiveCall);
  peer.on('disconnected',()=>{
    if(closed||peer.destroyed)return;
    toast('Bağlantı yenileniyor…');
    setTimeout(()=>{if(!closed&&peer.disconnected&&!peer.destroyed)peer.reconnect()},1500);
  });
}
boot().catch(()=>fail('Android System WebView güncellemesi gerekli'));
