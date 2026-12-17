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
