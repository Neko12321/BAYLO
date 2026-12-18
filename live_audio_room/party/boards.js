'use strict';
// All mutations run on the room owner. Keep engine state, seed and stock off the wire.
const BoardGames=(()=>{
  const {okey:O,ludo:L,Chess}=typeof module!=='undefined'?require('./vendor/engines.js'):BayloEngines;
  const modes={
    yuzbir:['101 Okey',2,'101 puan veya 5 çiftle aç, perlere işle ve son taşını at. En düşük ceza kazanır.',4],
    ludo:['Ludo',2,'6 atıp çık. Güvenli kareler dışında rakiplerini yakala. Dört piyonu da merkeze getir.',4],
    okey:['Klasik Okey',2,'14 taşı perlere ya da yedi çifte diz. Artan taşı seçip bit.',4],
    chess:['Satranç',2,'Taşı ve hedef kareyi seç. Mat yapan kazanır. Hamle süren 90 saniye.',2]
  };
  const has=m=>typeof m==='string'&&Object.hasOwn(modes,m);
  const tileGame=m=>m==='okey'||m==='yuzbir';
  const rng=()=>crypto.getRandomValues(new Uint32Array(1))[0]/4294967296;
  const last=a=>a[a.length-1];
  const bots=['Poyraz','Deniz','Ekin'];
  function addBot(t){
    if(!has(t.mode)||t.active||t.players.length>=modes[t.mode][3])return false;
    const i=bots.findIndex((_,i)=>!t.player('bot-'+i));
    if(i<0||!t.add({id:'bot-'+i,name:bots[i]+' · Bot',avatar:i+1}))return false;
    Object.assign(last(t.players),{bot:true,ready:true});
    return true;
  }
  function lobbyAction(t,e){
    if(e.t==='bot')return addBot(t);
    if(e.t==='removeBot'){
      const p=t.player(e.value);
      if(!p?.bot)return false;
      t.drop(p.id);return true;
    }
    if(e.t==='teams'&&tileGame(t.mode)&&t.players.length===4){
      t.teams=!t.teams;
      for(const p of t.players)p.ready=!!p.bot||p.id===t.host;
      t.set('lobby');
      return true;
    }
    return false;
  }
  function schedule(t){
    const b=t.board;
    const seat=tileGame(t.mode)?b.state.turn:t.mode==='ludo'?b.state.activeSeat:+(b.chess.turn()==='b');
    t.round=seat;
    t.set('board',t.players[seat].bot?(t.mode==='ludo'?.90:.74):(t.mode==='chess'?90:tileGame(t.mode)?55:24));
  }
  function begin(t){
    const b=t.board={notice:'',move:0,die:null,teams:!!t.teams&&t.players.length===4&&tileGame(t.mode)};
    if(tileGame(t.mode)){
      b.engine=t.mode==='okey'?O.classic:O.okey101;
      b.state=b.engine.createGame({players:t.players.length,teams:b.teams,seed:Array.from(crypto.getRandomValues(new Uint32Array(4))).join('.'),firstDealer:t.players.length-1,...(t.mode==='okey'?{maxHands:1}:{hands:1})});
    }else if(t.mode==='chess'){
      b.chess=new Chess();b.last=null;
    }else{
      const colors=t.players.length===2?['red','yellow']:['red','green','yellow','blue'];
      b.state=L.createGame('baylo',t.players.map((p,seat)=>({seat,playerId:p.id,name:p.name,color:colors[seat],isBot:!!p.bot,connected:true})),{...L.DEFAULT_SETTINGS,autoMoveSingleLegal:false});
    }
    schedule(t); return true;
  }
  function finish(t,seats,description){
    const winners=seats.map(i=>t.players[i]);
    const drawn=!winners.length||winners.length===t.players.length;
    if(!drawn)for(const p of winners)p.score+=25;
    t.finish((drawn?'Berabere':winners.map(p=>p.name).join(' & ')+' kazandı')+' · '+description);
  }
  function updateTiles(t,action){
    const b=t.board,s=b.state,i=s.turn,engine=b.engine;
    const result=engine.apply(s,{...action,player:i});
    if(!result.ok)return false;
    b.state=result.state;
    const n=b.state;
    const captions={meld:'per açtı',returnDiscard:'taşı geri verdi',layOff:'taş işledi',swapOkey:'okeyi aldı',showIndicator:'göstergeyi gösterdi',discard:'taş attı',draw:action.from==='pile'?'taş çekti':'soldan aldı'};
    b.notice=t.players[i].name+' '+(captions[action.type]||'');
    if(n.phase!=='playing'){
      const classic=t.mode==='okey';
      const sideWin=n.winners??[];
      const totals=classic?n.scores:engine.sideTotals(n);
      const seats=t.players.map((_,i)=>i).filter(i=>sideWin.includes(engine.sideOf(n,i)));
      const desc=totals.map((p,j)=>(b.teams?(j===0?'A':'B'):t.players[j].name)+' '+p).join(' · ');
      finish(t,seats,(classic?'Kalan puan':'Ceza')+' · '+desc);
    }else schedule(t);
    return true;
  }
  function tiles(t,value){
    if(!value||typeof value!=='object')return false;
    const {type,tile,from,melds,meld}=value;
    const s=t.board.state,owned=id=>Number.isInteger(id)&&s.racks[s.turn].includes(id);
    if(type==='draw'&&(from==='discard'||from==='pile'))return updateTiles(t,{type,from});
    if(type==='pass'||(type==='returnDiscard'&&t.mode==='yuzbir')||(type==='showIndicator'&&t.mode==='okey'))return updateTiles(t,{type});
    if(type==='discard'||(type==='finish'&&t.mode==='okey'))return owned(tile)&&updateTiles(t,{type,tile});
    if(t.mode!=='yuzbir')return false;
    if(type==='meld'&&Array.isArray(melds)&&melds.length>=1&&melds.length<=11&&melds.every(group=>
      Array.isArray(group)&&group.length>=2&&group.length<=13&&group.every(owned))){
      const ids=melds.flat();
      if(new Set(ids).size===ids.length)return updateTiles(t,{type,melds});
    }
    if(['layOff','swapOkey'].includes(type)&&owned(tile)&&Number.isInteger(meld)&&s.table.some(m=>m.id===meld))return updateTiles(t,{type,tile,meld});
    return false;
  }
  // Leave at least one tile to discard. When a whole hand is meldable, evaluate
  // the smaller arrangements as well so a legal closing action stays available.
  function proposal(rack,okey,pairs,first,need=101){
    const make=a=>pairs?O.okey101.findPairsOpening(a,okey,first?5:1):O.okey101.findBestOpening(a,okey,first?need:1);
    let best=make(rack);
    if(best.arrangement.leftover.length===0&&rack.length>1){
      let bestSmall;
      for(const tile of rack){
        const x=make(rack.filter(i=>i!==tile));
        if(!bestSmall||x.value>bestSmall.value)bestSmall=x;
      }
      if(bestSmall)best=bestSmall;
    }
    return {value:best.value,opens:best.opens,melds:best.arrangement.melds.map(g=>g.tiles)};
  }
  function tilesAuto(t){
    const b=t.board,s=b.state,i=s.turn,h=s.racks[i],engine=b.engine;
    if(t.players[i].bot&&s.step!=='draw'){
      if(t.mode==='okey'){
        const win=O.classic.findWinningDiscards(h,s.okey)[0];
        if(win&&updateTiles(t,{type:'finish',tile:win.tile}))return true;
        if(updateTiles(t,{type:'discard',tile:O.classic.suggestDiscard(h,s.okey)}))return true;
      }else{
        const opened=s.openings.find(x=>x.player===i);
        if(h.length>2){
          for(const pairs of [false,true]){
            if(opened&&pairs!==(opened.kind==='pairs'))continue;
            const pick=proposal(h,s.okey,pairs,!opened);
            if(pick.opens&&pick.melds.length&&updateTiles(t,{type:'meld',melds:pick.melds}))return true;
          }
        }
        if(opened&&h.length>1){
          const fit=engine.findLayoffs(h,s.table,s.okey)[0];
          if(fit&&updateTiles(t,{type:'layOff',tile:fit.tile,meld:fit.meld}))return true;
        }
        if(updateTiles(t,{type:'discard',tile:engine.suggestDiscard(h,s.table,s.okey)}))return true;
      }
    }
    if(t.players[i].bot&&s.step==='draw'&&t.mode==='okey'){
      const prev=last(s.discards[(i+s.discards.length-1)%s.discards.length]);
      if(prev!=null&&O.arrangeRuns(h.concat(prev),s.okey).meldedCount>O.arrangeRuns(h,s.okey).meldedCount){
        if(updateTiles(t,{type:'draw',from:'discard'}))return true;
      }
    }
    const a=engine.getTimeoutAction(s);
    return a?updateTiles(t,a):false;
  }
  function ludo(t,type,id,auto=false){
    const b=t.board,old=b.state;
    let state={...old,log:[]};
    const i=old.activeSeat,txt=t.players[i].name;
    if(type==='roll'&&old.phase==='awaiting_roll'){
      state=L.rollDie(state,rng);
      b.die=state.log[0].data.value;
      b.who=i;
      b.notice=txt+' '+b.die+' attı';
      if(state.phase==='awaiting_roll')b.notice+=' · Üçüncü 6, sıra geçti';
      else if(!L.getLegalMoves(state).length){state=L.advanceTurn(state);b.notice+=' · Hamle yok'}
      b.path=null;
    }else if(type==='pawn'&&state.phase==='awaiting_move'){
      if(!auto&&!L.getLegalMoves(state).some(a=>a.tokenId===id))return false;
      state=auto?L.normalBot(state,rng):L.applyMove(state,id);
      b.path=state.log.find(e=>e.type==='moved').data;
      b.notice=txt+(state.log.some(e=>e.type==='captured')?' bir piyon yakaladı':b.path.to===56?' merkeze ulaştı':' ilerledi');
      if(state.phase==='finished'){
        b.state=state;finish(t,[i],'Dört piyon merkezde');return true;
      }
      state=L.advanceTurn(state);
      if(state.activeSeat===i)b.notice+=' · Tekrar at';
    }else return false;
    b.state=state;schedule(t);return true;
  }
  function chessCode(m){return m.from+m.to+(m.promotion||'')}
  function chessMove(t,v){
    const b=t.board,c=b.chess;
    if(typeof v!=='string'||!/^[a-h][1-8][a-h][1-8][qrbn]?$/.test(v))return false;
    const choice=c.moves({verbose:true,square:v.slice(0,2)}).find(m=>chessCode(m)===v);
    if(!choice)return false;
    const i=t.round;
    c.move(choice);
    b.last=v;
    b.notice=choice.san.replace(/[KQRBN]/g,ch=>({K:'Ş',Q:'V',R:'K',B:'F',N:'A'})[ch])+(c.inCheck()?' · Şah!':'');
    if(c.isCheckmate())finish(t,[i],'Şah mat');
    else if(c.isDraw())finish(t,[],c.isStalemate()?'Pat':c.isInsufficientMaterial()?'Yetersiz taş':c.isThreefoldRepetition()?'Üç tekrar':'50 hamle');
    else schedule(t);
    return true;
  }
  function chessBot(t){
    const c=t.board.chess,piece={p:1,n:3,b:3,r:5,q:9,k:100};
    let best=-Infinity,choice;
    for(const m of c.moves({verbose:true})){
      let score=(piece[m.captured]||0)+(piece[m.promotion]||0)+rng()*.25;
      if('cdef'.includes(m.to[0])&&'3456'.includes(m.to[1]))score+=.16;
      c.move(m);
      if(c.isCheckmate())score+=1000;
      else {
        if(c.inCheck())score+=.3;
        if(c.isAttacked(m.to,c.turn()))score-=piece[m.promotion||m.piece]*.9;
      }
      c.undo();
      if(score>best){best=score;choice=chessCode(m)}
    }
    return chessMove(t,choice);
  }
  function act(t,id,e){
    if(id!==t.turn.id||t.turn.bot)return false;
    if(e.t==='resign'&&t.mode==='chess'){
      finish(t,[1-t.round],'Rakip terk etti');return true;
    }
    if(tileGame(t.mode))return e.t==='tile'&&tiles(t,e.value);
    if(t.mode==='chess')return e.t==='piece'&&chessMove(t,e.value);
    return ludo(t,e.t,e.value);
  }
  function tick(t){
    if(tileGame(t.mode))return tilesAuto(t);
    if(t.mode==='ludo')return ludo(t,t.board.state.phase==='awaiting_move'?'pawn':'roll',null,true);
    if(t.turn.bot)return chessBot(t);
    finish(t,[1-t.round],'Süre doldu');return true;
  }
  function snapshot(t,seat){
    const b=t.board;
    if(tileGame(t.mode)){
      const v=b.engine.getPlayerView(b.state,seat);
      return {rack:v.rack,indicator:v.indicator,okey:v.okey,stock:v.drawPileSize,step:v.step,
        discards:v.discards.map(a=>last(a)??null),counts:v.rackSizes,table:v.table??[],
        openings:v.openings??[],drawn:seat===b.state.turn?v.drawn??null:null,taken:seat===b.state.turn?v.taken??null:null,
        allowed:b.engine.getAllowedActions(b.state,seat),teams:b.teams,notice:b.notice};
    }
    if(t.mode==='ludo'){
      const s=b.state;
      return {phase:s.phase,die:b.die,who:b.who,path:b.path,notice:b.notice,colors:s.players.map(p=>p.color),
        pieces:s.players.map(p=>p.tokens.map(x=>x.progress)),legal:seat===t.round?L.getLegalMoves(s):[]};
    }
    const c=b.chess;
    return {position:c.board().flat().map(p=>p?p.color+p.type:''),legal:seat===t.round?c.moves({verbose:true}).map(chessCode):[],
      notice:b.notice,check:c.inCheck(),last:b.last,number:c.moveNumber()};
  }
  return {modes,has,tileGame,begin,addBot,lobbyAction,act,tick,snapshot,proposal};
})();
if(typeof module!=='undefined')module.exports=BoardGames;
