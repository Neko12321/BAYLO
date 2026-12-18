const test=require('node:test'), assert=require('node:assert/strict');
const {Table,modes}=require('./table.js');
function create(mode,n=modes[mode][1]){
  const t=new Table({id:'0',name:'A'},'Grup',mode);
  for(let i=1;i<n;i++){
    assert(t.add({id:String(i),name:'Oyuncu'}));
    assert(t.act(String(i),{t:'ready',n:0}));
  }
  assert(t.act('0',{t:'start',n:0}));
  return t;
}
test('Owners approve up to six, turns reject nonmembers, invalid packets and stale actions',()=>{
  const t=create('song',6);
  assert.equal(t.add({id:'11'}),false);
  assert.equal(t.act('X',{n:t.nonce,t:'pass'}),false);
  assert.equal(t.act('1',{n:t.nonce,t:'pass'}),false);
  assert.equal(t.act('0',{n:t.nonce-1,t:'pass'}),false);
  t.drop('2');assert.equal(t.phase,'lobby');assert.equal(t.serial,0);
});
test('Artist only, censored word, chat guess, both drawing turns',()=>{
  let t=create('draw');
  for(let i=0;i<2;i++){
    let owner=String(i),other=String(1-i);
    const e={t:'line',n:t.nonce,value:[2,10,20,90,2,6]};
    assert.equal(t.view(other).word,undefined);assert.equal(t.view(owner).word,t.word);
    assert.equal(t.act(other,e),false);assert(t.act(owner,e));
    assert.equal(t.act(owner,{...e,value:[0,2,2,-1,1,1]}),false);
    assert(t.act(other,{t:'chat',text:t.word}));
    if(!i)t.tick(t.end);
  }
  assert.equal(t.phase,'result');assert.equal(t.serial,1);
});
test('Private pair and secret ballots, duplicate vote rejection',()=>{
  const t=create('mole',4);
  assert.equal(new Set(t.ids.map(id=>t.view(id).word)).size,2);
  assert(!('spy' in t.view('0')));
  while(t.phase==='clue')t.tick(t.end);
  for(const id of t.ids){
    const value=id===t.spy?t.ids.find(v=>v!==id):t.spy;
    const e={t:'vote',n:t.nonce,value};
    assert(t.act(id,e));assert.equal(t.act(id,e),false);
  }
  assert.equal(t.phase,'result');assert.equal(t.player(t.spy).score,0);
});
test('A singer cannot award stars to themself',()=>{
  const t=create('song');
  for(let i=0;i<2;i++){
    assert(t.act(String(i),{t:'pass',n:t.nonce}));
    assert(!t.act(String(i),{t:'rate',n:t.nonce,value:5}));
    assert(t.act(String(1-i),{t:'rate',n:t.nonce,value:4}));
    if(!i)t.tick(t.end);
  }
  assert.equal(t.phase,'result');assert.deepEqual(t.players.map(p=>p.score),[4,4]);
});
test('Race has six rounds with only one winner per round',()=>{
  const t=create('single');
  for(let i=0;i<6;i++){
    const e={t:'guess',value:t.odd,n:t.nonce};
    assert(t.act('1',e));assert(!t.act('0',e));
    if(i<5)t.tick(t.end);
  }
  assert.equal(t.phase,'result');assert.equal(t.player('1').score,60);
});
test('Bingo rejects undrawn balls and honors a completed row',()=>{
  const t=create('bingo');
  const b=t.view('1').board;
  assert(!t.act('1',{t:'mark',value:b.tiles[0],n:t.nonce}));
  for(let i=0;i<36;i++)t.tick(t.end);
  for(const value of b.tiles.slice(0,4))assert(t.act('1',{t:'mark',value,n:t.nonce}));
  assert.equal(t.phase,'result');assert.equal(t.player('1').score,25);
});
test('Full Batak deal validates turn, hidden hands and thirteen tricks',()=>{
  for(let trial=0;trial<50;trial++){
    const t=create('cards');
    assert(!('hands' in t.view('0')));
    for(const id of t.ids)assert(t.act(id,{t:'bid',value:3,n:t.nonce}));
    const used=new Set();
    for(let i=0;i<52;i++){
      if(t.phase==='take')t.tick(t.end);
      const right=String(t.seat),wrong=String((t.seat+1)%4);
      const card=t.view(right).legal[0];
      assert(!used.has(card));used.add(card);
      const e={t:'card',value:card,n:t.nonce};
      assert(!t.act(wrong,e));assert(t.act(right,e));
    }
    assert.equal(t.phase,'result');assert.equal(t.wins.reduce((a,b)=>a+b),13);
  }
});

const boards=require('./boards.js');
const rulebook=require('./vendor/engines.js');
test('Both Okey modes keep hands and the stock private and enforce turn order',()=>{
  for(const mode of ['yuzbir','okey']){
    const t=create(mode,4);
    const v=t.view('0'),other=t.view('1');
    assert.equal(v.board.rack.length,mode==='okey'?15:22);
    assert(!other.board.rack.some(id=>v.board.rack.includes(id)));
    assert.equal(v.board.racks,undefined);
    assert.equal(v.board.drawPile,undefined);
    const tx={t:'tile',n:t.nonce,value:{type:'discard',tile:v.board.rack[0]}};
    assert(!t.act('1',tx));
    assert(!t.act('0',{...tx,value:{type:'discard',tile:other.board.rack[0]}}));
    assert(t.act('0',tx));
    assert(!t.act('0',tx));
    assert.equal(t.view('1').board.discards[0],tx.value.tile);
    assert(t.act('1',{t:'tile',n:t.nonce,value:{type:'draw',from:'pile'}}));
    assert.equal(t.view('0').board.drawn,null);
    assert.equal(t.view('1').board.stock,v.board.stock-1);
    t.drop('2');assert.equal(t.phase,'lobby');assert.equal(t.board,null);
  }
});
test('Teams require four seats. A 101 opening must be unique, owned and worth at least 101',()=>{
  const t=new Table({id:'0',name:'A'},'Grup','yuzbir');
  while(boards.addBot(t)){}
  assert.equal(t.players.length,4);
  assert(!t.act('bot-0',{t:'teams',n:t.nonce}));
  assert(t.act('0',{t:'teams',n:t.nonce}));
  assert(t.begin());assert(t.view('0').board.teams);
  const o=rulebook.okey.okey101;
  const s=t.board.state=o.createGame({players:4,teams:true,seed:1,firstDealer:3,hands:1});
  const pick=boards.proposal(s.racks[0],s.okey,false,true);
  assert(pick.opens&&pick.value>=101);
  const meld=melds=>t.act('0',{t:'tile',n:t.nonce,value:{type:'meld',melds}});
  assert(!meld([pick.melds[0],pick.melds[0]]));assert(!meld([pick.melds[0]]));
  assert(meld(pick.melds));
  assert.equal(t.view('bot-2').board.table.length,pick.melds.length);
  assert.equal(o.sideOf(s,0),o.sideOf(s,2));
  assert.notEqual(o.sideOf(s,0),o.sideOf(s,1));
});
test('Ludo rejects out-of-turn rolling and validates the specific pawn',()=>{
  const t=create('ludo');
  assert(!t.act('1',{n:t.nonce,t:'roll'}));
  assert(!t.act('0',{n:t.nonce,t:'pawn',value:0}));
  t.board.state=rulebook.ludo.rollDie(t.board.state,()=>.95);
  assert.equal(t.view('0').board.legal.length,4);
  assert(!t.act('0',{n:t.nonce,t:'pawn',value:4}));
  assert(t.act('0',{n:t.nonce,t:'pawn',value:2}));
  assert.equal(t.view('1').board.pieces[0][2],0);
  assert.equal(t.turn.id,'0');
});
test('Chess rejects illegal moves, awards checkmate once and resets cleanly',()=>{
  const t=create('chess');
  const move=value=>t.act(t.turn.id,{n:t.nonce,t:'piece',value});
  assert(!move('g1g5'));assert(!move('e2e4q'));
  assert(!t.act('1',{n:t.nonce,t:'piece',value:'e2e4'}));
  for(const m of ['f2f3','e7e5','g2g4','d8h4'])assert(move(m));
  assert.equal(t.phase,'result');assert.match(t.result,/Şah mat/);
  assert.equal(t.players[1].score,25);assert(!move('d8h4'));
  assert(t.act('0',{n:t.nonce,t:'reset'}));assert.equal(t.serial,1);
});
test('With bots each game can play to completion, then restart',()=>{
  for(const mode of Object.keys(boards.modes)){
    const t=new Table({id:'0',name:'A'},'Grup',mode);
    while(boards.addBot(t)){}
    assert(t.begin());t.players[0].bot=true;
    for(let i=0;i<1800&&t.active;i++)assert(t.tick(Infinity),mode);
    assert.equal(t.phase,'result',mode);assert(t.result);
    assert(t.begin());assert.equal(t.phase,'board');
  }
});

