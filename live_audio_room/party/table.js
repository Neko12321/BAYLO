'use strict';
// Authoritative, per-invite state. The host keeps all secrets and sends only
// an individual player's view. Commands carry the current turn nonce.
const boardRules=typeof module!=='undefined'?require('./boards.js'):BoardGames;
const modes = {
  ...boardRules.modes,
  draw: ['Çiz & Bil', 2, 'Sırayla çiz. Kelimeyi ilk bulan en çok puanı alır.'],
  mole: ['Köstebek Kim', 3, 'Birinin kelimesi farklı. İpucu ver, dinle ve gizli oy kullan.'],
  song: ['Mikrofon Bende', 2, 'Kelimeyi içeren bir şarkı söyle. Diğerleri yıldız versin.'],
  single: ['TEK', 2, 'Altı turda farklı simgeyi ilk yakalayan puanı kapar.'],
  bingo: ['Bingo', 2, 'Çıkan sayılara dokun. İlk sırayı tamamlayan kazanır.'],
  cards: ['Batak', 4, 'Dört oyuncu, 13 el. Koz maça. Hedefine ulaşmaya çalış.']
};
const wordPairs=[
 ['çay','kahve'],['deniz','göl'],['gitar','keman'],['vapur','gemi'],['pide','lahmacun'],
 ['perde','panjur'],['yaz','bahar'],['karpuz','kavun'],['tavşan','sincap'],['orman','park'],
 ['tren','metro'],['kutu','paket'],['kitap','dergi'],['yağmur','kar'],['uçak','helikopter'],
 ['kalem','fırça'],['simit','poğaça'],['limon','portakal'],['sinema','tiyatro'],['atkı','bere']
];
const songWords='gece kalp hayat rüzgâr aşk bahar sabah sen git deniz güneş gözler şehir bana yıldız dans dünya'.split(' ');
const artWords='balon gözlük çilek elma pasta şemsiye gitar gemi kamera penguen kaplumbağa kedi tavşan bulut tren uzay araba kale ayakkabı masa güneş ağaç salıncak dağ paten çanta palmiye bisiklet'.split(' ');
const icons=[['🍋','🍊'],['🌝','🌚'],['🌼','🌻'],['🥎','🎾'],['🌃','🌆'],['🦊','🐱'],['☀️','🌞'],['💗','💖'],['🐬','🐳'],['⚾','🏐'],['🕗','🕘']];
const deck = n=>Array.from({length:n},(_,i)=>i);
function shuffle(a) {
  const b=[...a];
  for(let i=b.length-1;i>0;i--){
    const j=Math.floor(Math.random()*(i+1));
    [b[i],b[j]]=[b[j],b[i]];
  }
  return b;
}
const pick=a=>a[Math.floor(Math.random()*a.length)];
const clean=(s,max=32)=>typeof s==='string'?s.replace(/[\x00-\x1f\x7f-\x9f\u202A-\u202E\u2066-\u2069]/g,' ').trim().slice(0,max):'';
const normalize=s=>s.toLocaleLowerCase('tr').replaceAll('ı','i').normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9]/g,'');
const suit=c=>Math.floor(c/13);
const cardName=v=>['2','3','4','5','6','7','8','9','10','J','Q','K','A'][v%13]+['♣','♦','♥','♠'][suit(v)];

class Table {
  constructor(host,title,mode='draw'){
    this.host=host.id;
    this.title=clean(title,32)||'Arkadaş masası';
    this.players=[];
    this.mode=Object.hasOwn(modes,mode)?mode:'draw';
    this.phase='lobby';
    this.nonce=0;
    this.serial=0;this.teams=false;this.board=null;
    this.round=0;
    this.log=[];
    this.result='';
    this.strokes=[];
    this.add(host);
  }
  get ids(){return this.players.map(p=>p.id)}
  get active(){return !['lobby','result'].includes(this.phase)}
  get turn(){return this.players[this.round%this.players.length]}
  player(id){return this.players.find(p=>p.id===id)}
  add({id,name,avatar}){
    if(this.active||this.players.length>=6||this.player(id)||typeof id!=='string'||!id)return false;
    const cleanName=clean(name,20)||'Oyuncu';
    let nick=cleanName,number=2;
    while(this.players.some(p=>p.name===nick))nick=cleanName.slice(0,17)+' '+(number++);
    this.players.push({id,name:nick,avatar:[0,1,2,3].includes(+avatar)?+avatar:0,score:0,mic:false,ready:id===this.host});
    return true;
  }
  drop(id){
    if(id===this.host||!this.player(id))return;
    const name=this.player(id).name;
    this.players=this.players.filter(p=>p.id!==id);
    this.teams=false;
    if(this.active){this.lobby();this.say('BAYLO',name+' ayrıldı. Tur iptal edildi.')}
  }
  say(name,text) {
    this.log.push({name,text});
    this.log=this.log.slice(-24);
  }
  set(phase,seconds=0){
    this.phase=phase;this.nonce++;
    this.end=seconds?Date.now()+seconds*1000:0;
  }
  lobby(){
    this.set('lobby');
    this.strokes=[];this.result='';this.board=null;this.round=0;
    for(const p of this.players)p.ready=!!p.bot||p.id===this.host;
  }
  finish(text) {
    this.set('result');
    this.result=text;
    this.serial++;
    this.strokes=[];
    for(const p of this.players)p.ready=!!p.bot||p.id===this.host;
  }
  enough(){
    return this.players.length>=modes[this.mode][1] && this.players.length<=(modes[this.mode][3]||6) &&
      (this.mode!=='cards'||this.players.length===4) && this.players.every(p=>p.ready);
  }
  begin(){
    if(this.active||!this.enough())return false;
    this.round=0;this.result='';this.answers=new Map();
    this.log=[];this.strokes=[];
    if(boardRules.has(this.mode))return boardRules.begin(this);
    if(this.mode==='mole'){
      this.spy=pick(this.ids);
      this.pair=shuffle(pick(wordPairs));
      this.set('clue',25);
    }
    if(this.mode==='draw'){this.art=shuffle(artWords);this.newDrawing();}
    if(this.mode==='song'){this.prompts=shuffle(songWords);this.set('song',35);}
    if(this.mode==='single'){this.symbols=shuffle(icons);this.newRace();}
    if(this.mode==='bingo'){
      this.balls=shuffle(deck(36).map(i=>i+1));this.drawn=[];
      this.boards=new Map(this.ids.map(id=>[id,{tiles:shuffle(this.balls).slice(0,16),marked:[]}]));
      this.set('bingo',2);
    }
    if(this.mode==='cards'){
      const all=shuffle(deck(52));
      this.hands=this.players.map((_,i)=>all.slice(13*i,13*i+13).sort((a,b)=>a-b));
      this.trick=[];this.broken=false;this.leader=0;this.wins=[0,0,0,0];
      this.set('bid',25);
    }
    return true;
  }
  newDrawing(){
    this.word=this.art.pop();
    this.strokes=[];this.answers.clear();this.set('draw',60);
  }
  newRace(){
    this.odd=Math.floor(Math.random()*(16+(this.round>=3?9:0)));
    this.answers.clear();
    this.set('single',10);
  }
  nextClue(){
    this.round++;
    if(this.round===this.players.length){this.answers.clear();this.set('vote',25)}
    else this.set('clue',25);
  }
  resolveVote(){
    const counts=this.ids.map(id=>[...this.answers.values()].filter(x=>x===id).length);
    const high=Math.max(...counts);
    const caught=counts.filter(n=>n===high).length===1 && this.ids[counts.indexOf(high)]===this.spy;
    for(const p of this.players)if((p.id===this.spy)!==caught)p.score+=p.id===this.spy?30:15;
    this.finish((caught?'Köstebek yakalandı! ':'Köstebek kaçtı! ')+this.player(this.spy).name+' · '+this.pair.join(' / '));
  }
  intermission(text){
    this.result=text;
    if(this.round+1===(this.mode==='single'?6:this.players.length))return this.finish(text);
    this.set('between',4);
  }
  finishSong(){
    const points=[...this.answers.values()].reduce((a,b)=>a+b,0);
    this.turn.score+=points;
    this.intermission(this.turn.name+'  +'+points+' yıldız');
  }
  finishDrawing(){
    this.intermission('Kelime “'+this.word+'” · '+this.answers.size+' kişi bildi');
  }
  tick(now=Date.now()){
    if(!this.end||now<this.end)return false;
    switch(this.phase){
      case 'board':return boardRules.tick(this);
      case 'between':
        this.round++;this.result='';this.answers.clear();
        if(this.mode==='draw')this.newDrawing();
        if(this.mode==='song')this.set('song',35);
        if(this.mode==='single')this.newRace();
        break;
      case 'draw':this.finishDrawing();break;
      case 'clue':this.nextClue();break;
      case 'vote':this.resolveVote();break;
      case 'song':this.set('rate',12);break;
      case 'rate':this.finishSong();break;
      case 'single':this.intermission('Süre doldu!');break;
      case 'bingo':
        if(!this.balls.length){this.finish('Tüm toplar çekildi.');break}
        this.drawn.push(this.balls.pop());this.end=now+(this.balls.length?2400:12000);break;
      case 'bid':
        for(const id of this.ids)if(!this.answers.has(id))this.answers.set(id,3);
        this.set('cards',22);break;
      case 'cards':this.playCard(this.legal()[0]);break;
      case 'take':
        this.leader=this.taker;this.round++;this.trick=[];this.set('cards',22);break;
      default:return false;
    }
    return true;
  }
  get seat(){return (this.leader+this.trick.length)%4}
  strength(v){return (suit(v)===3?26:suit(v)===suit(this.trick[0])?13:0)+v%13}
  legal(){
    const hand=this.hands[this.seat];
    if(!this.trick.length){
      const plain=hand.filter(c=>suit(c)!==3);
      return !this.broken&&plain.length?plain:hand;
    }
    let options=hand.filter(v=>suit(v)===suit(this.trick[0]));
    if(!options.length)options=hand.filter(c=>suit(c)===3);
    if(!options.length)return hand;
    const higher=options.filter(c=>this.trick.every(v=>this.strength(c)>this.strength(v)));
    return higher.length?higher:options;
  }
  playCard(c){
    const hand=this.hands[this.seat];
    hand.splice(hand.indexOf(c),1);
    this.trick.push(c);
    if(suit(c)===3)this.broken=true;
    if(this.trick.length<4){this.set('cards',22);return;}
    const top=this.trick.reduce((a,b)=>this.strength(a)>this.strength(b)?a:b);
    this.taker=(this.leader+this.trick.indexOf(top))%4;
    this.wins[this.taker]++;
    if(this.round<12){this.set('take',2);return;}
    this.players.forEach((p,i)=>{
      const bid=this.answers.get(p.id);
      p.score+=this.wins[i]>=bid?this.wins[i]:-bid;
    });
    this.finish(this.players.map((p,i)=>p.name+' '+this.wins[i]+'/'+this.answers.get(p.id)).join(' · '));
  }
  act(id,e){
    const p=this.player(id);
    if(!p || !e || typeof e!=='object')return false;
    const owner=id===this.host;
    if(e.t==='mic'){p.mic=e.on===true;return true}
    if(e.t==='chat'){
      const text=clean(e.text,120);
      if(!text)return false;
      if(this.phase==='draw'){
        if(this.turn===p ||this.answers.has(id))return false;
        if(normalize(text)===normalize(this.word)){
          const pts=10+(this.players.length-this.answers.size)*2;
          this.answers.set(id,true);p.score+=pts;this.turn.score+=5;
          this.say('BAYLO',p.name+' bildi! +'+pts);
          if(this.answers.size===this.players.length-1)this.finishDrawing();
          return true;
        }
      }
      this.say(p.name,text);return true;
    }
    if(e.n!==this.nonce)return false;
    if(e.t==='reset'&&owner){this.lobby();return true}
    if(!this.active){
      if(owner&&boardRules.has(this.mode)&&boardRules.lobbyAction(this,e))return true;
      if(e.t==='mode'&&owner&&typeof e.mode==='string'&&Object.hasOwn(modes,e.mode)){
        this.players=this.players.filter(p=>!p.bot);this.teams=false;
        this.mode=e.mode;this.lobby();return true;
      }
      if(e.t==='ready'&&!owner){p.ready=!p.ready;return true}
      if(e.t==='start'&&owner)return this.begin();
      return false;
    }
    if(this.phase==='board')return boardRules.act(this,id,e);
    const v=e.value;
    switch(this.phase){
      case 'draw':
        if(p!==this.turn)return false;
        if(e.t==='pass'){this.finishDrawing();return true}
        if(e.t==='clear'){this.strokes=[];return true}
        if(e.t==='line' && this.strokes.length<2200 && Array.isArray(v)&&v.length===6 &&
          v.every((n,i)=>Number.isInteger(n)&&n>=0&&n<=(i===4?6:i===5?18:1000))){
          this.strokes.push(v);return true;
        }
        break;
      case 'clue':
        if(p===this.turn&&e.t==='pass'){this.nextClue();return true}
        break;
      case 'vote':
        if(e.t==='vote'&&v!==id&&this.player(v)&&!this.answers.has(id)){
          this.answers.set(id,v);if(this.answers.size===this.players.length)this.resolveVote();
          return true;
        }
        break;
      case 'song':
        if(p===this.turn&&e.t==='pass'){this.set('rate',12);return true}
        break;
      case 'rate':
        if(p!==this.turn&&e.t==='rate'&&[1,2,3,4,5].includes(v)&&!this.answers.has(id)){
          this.answers.set(id,v);if(this.answers.size===this.players.length-1)this.finishSong();
          return true;
        }
        break;
      case 'single':
        if(e.t==='guess'&&Number.isInteger(v)&&v>=0&&v<(this.round>=3?25:16)&&!this.answers.has(id)){
          this.answers.set(id,true);
          if(this.odd===v){p.score+=10;this.intermission(p.name+' yakaladı! +10')}
          else if(this.answers.size===this.players.length)this.intermission('Bu tur kimse bulamadı.');
          return true;
        }
        break;
      case 'bingo':{
        const b=this.boards.get(id);
        if(e.t!=='mark'||!this.drawn.includes(v)||!b.tiles.includes(v)||b.marked.includes(v))return false;
        b.marked.push(v);
        const line=(start,step)=>[0,1,2,3].every(k=>b.marked.includes(b.tiles[start+k*step]));
        if(line(0,5)||line(3,3)||[0,1,2,3].some(n=>line(n*4,1)||line(n,4))){
          p.score+=25;this.finish('Bingo! '+p.name+' +25');
        }
        return true;
      }
      case 'bid':
        if(e.t==='bid'&&Number.isInteger(v)&&v>=1&&v<=13&&!this.answers.has(id)){
          this.answers.set(id,v);
          if(this.answers.size===4)this.set('cards',22);
          return true;
        }
        break;
      case 'cards':
        if(this.seat===this.ids.indexOf(id)&&e.t==='card'&&this.legal().includes(v)){
          this.playCard(v);return true;
        }
        break;
    }
    return false;
  }
  view(id){
    if(!this.player(id))return null;
    const v={title:this.title,mode:this.mode,host:this.host,players:this.players,phase:this.phase,n:this.nonce,
      round:this.round,result:this.result,log:this.log,serial:this.serial,active:this.active,canStart:this.enough(),
      remaining:Math.max(0,(this.end||0)-Date.now()),turn:this.turn.id,answered:!!this.answers?.has(id),
      answerCount:this.answers?.size||0};
    v.teams=this.teams;
    if(this.phase==='board')v.board=boardRules.snapshot(this,this.ids.indexOf(id));
    if(this.phase==='clue'||this.phase==='vote')v.word=this.pair[id===this.spy?1:0];
    if(this.phase==='draw'){
      if(id===this.turn.id || v.answered)v.word=this.word;
      v.length=this.word.length;
    }
    if(this.phase==='song'||this.phase==='rate')v.word=this.prompts[this.round];
    if(this.phase==='single')v.grid=deck(this.round>=3?25:16).map(i=>this.symbols[this.round][i===this.odd?1:0]);
    if(this.phase==='bingo')Object.assign(v,{board:this.boards.get(id),drawn:this.drawn});
    if(['bid','cards','take'].includes(this.phase)) {
      const seat=this.ids.indexOf(id);
      Object.assign(v,{hand:this.hands[seat],legal:this.phase==='cards'&&seat===this.seat?this.legal():[],
        wins:this.wins,trick:this.trick,leader:this.leader,next:this.phase==='take'?this.taker:this.seat,
        bids:this.ids.map(other=>this.phase==='bid'&&id!==other?null:this.answers.get(other))});
    }
    return v;
  }
}
if(typeof module!=='undefined')module.exports={Table,modes};
