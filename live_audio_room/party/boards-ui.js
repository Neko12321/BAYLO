'use strict';
// All hands, clocks, turns and legal moves come from the owner's Table.
// Only the choice of layout and the current selection stay on this device.
const BoardUI=(()=>{
  const {okey:O,ludo:L}=BayloEngines;
  const div=(cls,text)=>element('div',text,cls);
  const colors={red:'#ed4353',green:'#0fad73',yellow:'#f8b416',blue:'#3683ef'};
  const names={red:'Kırmızı',green:'Yeşil',yellow:'Sarı',blue:'Mavi',black:'Siyah'};
  let selected=null,order='run',pickFrom='',lastMode='';
  function reset(){selected=null;order='run';pickFrom='';lastMode=''}
  function lobby(s,box){
    const max=modes[s.mode][3];
    const options=div('board-options');
    if(owner&&s.players.length<max)options.append(paletteButton('bot',null,'+ Bot ekle','soft'));
    if(BoardGames.tileGame(s.mode)&&s.players.length===4){
      if(owner)options.append(paletteButton('teams',null,s.teams?'Eşli  ✓':'Eşli oyna',s.teams?'':'soft'));
      if(s.teams)options.append(element('p','A takımı  ·  '+s.players[0].name+' ve '+s.players[2].name+'\nB takımı  ·  '+s.players[1].name+' ve '+s.players[3].name));
    }
    if(options.childElementCount)box.append(options);
  }
  function draw(s,box,changed){
    const b=s.board,i=s.players.findIndex(p=>p.id===me),mine=s.turn===me;
    if(!b||!BoardGames.has(s.mode)||i<0)return;
    const kids=el('members').children;
    s.players.forEach((p,j)=>{
      const chip=kids[j],sub=chip.querySelector('small');
      if(b.colors){
        chip.style.setProperty('--tint',colors[b.colors[j]]);
        sub.textContent=names[b.colors[j]]+' · '+b.pieces[j].filter(x=>x===56).length+'/4';
      }else if(b.counts)sub.textContent=b.counts[j]+' taş'+(b.openings.some(x=>x.player===j)?' ✓':'');
      else sub.textContent=j?'Siyah':'Beyaz';
    });
    if(!changed&&lastMode===s.mode&&box.children.length)return;
    if(lastMode!==s.mode)reset();
    lastMode=s.mode;pickFrom='';
    const redraw=()=>draw(s,box,true);
    const info=div('b-info'+(mine?' mine':''));
    const caption=div('b-turn');
    let hint=mine?'Sıra sende':nameOf(s.turn)+' oynuyor';
    if(mine&&b.rack)hint=b.step==='draw'?'Taş çek':s.mode==='okey'?'Taş seç ve at':'Per aç veya taş at';
    if(mine&&b.pieces)hint=b.phase==='awaiting_roll'?'Zar at':'Bir piyon seç';
    caption.append(element('b',hint),element('small',b.notice|| (b.position?(i?'Siyah taşlar sende':'Beyaz taşlar sende'):b.teams?'Eşli oyun · '+(i%2?'B':'A')+' takımı':b.pieces?'Çıkmak için 6 at':s.mode==='okey'?'14 taş veya 7 çift':'101 puan veya 5 çift')));
    info.append(caption,button('?',()=>{
      const actions=[];
      if(owner)actions.push(['Masaya dön',()=>ask('Bu el iptal edilsin mi?',[['Eli iptal et',()=>command('reset')]])]);
      if(mine&&b.position)actions.push(['Terk et',()=>ask('Rakibin bu oyunu kazanacak.',[['Terk et',()=>command('resign')]])]);
      ask(modes[s.mode][2],actions);
    },'soft rules'));
    box.replaceChildren(info);
    if(b.rack)tiles(s,box,i,mine,redraw);
    if(b.pieces)ludo(b,box,i,mine);
    if(b.position)chess(b,box,i,mine);
  }
  function token(id,okey){
    const key=id==='key',face=key?okey:id==null?null:O.tileFace(id);
    if(!face)return element('span','–','stone empty');
    const wild=!key&&O.isOkey(id,okey),fake=face.kind==='falseJoker';
    const number=fake?'✦':face.number;
    const x=element('span',number,'stone '+(fake?'joker':face.color)+(wild?' wild':''));
    x.setAttribute('aria-label',fake?'Sahte okey':(wild?'Okey ':'')+names[face.color]+' '+number);
    return x;
  }
  function tiles(s,box,i,mine,redraw){
    const b=s.board,a=b.allowed,h=b.rack,classic=s.mode==='okey',side=b.discards[(i+b.discards.length-1)%b.discards.length];
    const send=(type,args={})=>command('tile',{type,...args});
    const board=div('felt');
    const strip=div('supply');
    const stack=(label,chip,from,live)=>{
      const item=from?button('',()=>send('draw',{from}),'pile '+from,!live):div('pile');
      item.append(chip,element('small',label));
      strip.append(item);
    };
    stack('Gösterge',token(b.indicator,b.okey));
    stack('Okey',token('key',b.okey));
    stack('Soldan al',token(side,b.okey),'discard',mine&&a.drawFromDiscard);
    stack('Taş çek',element('span',b.stock,'stone deck'),'pile',mine&&a.drawFromPile);
    board.append(strip);
    if(!classic&&b.table.length){
      const area=div('melds');
      for(const group of b.table){
        const set=div('meld');
        for(const id of group.tiles)set.append(token(id,b.okey));
        area.append(set);
      }
      board.append(area);
    }
    const opened=b.openings.find(p=>p.player===i);
    if(!h.includes(selected))selected=null;
    const pair=order==='pair';
    const plan=pair?O.arrangePairs(h,b.okey):O.arrangeRuns(h,b.okey,classic?{}:{objective:'points',highOne:false});
    const score=pair?plan.melds.length+' çift':classic?plan.meldedCount+' / 14 taş':plan.points+' puan';
    const sorter=div('sorting');
    sorter.append(element('b',score));
    for(const [key,title] of [['run','Seri diz'],['pair','Çift diz']]){
      sorter.append(button(title,()=>{order=key;redraw()},key===order?'':'white'));
    }
    const rack=div('rack'+(classic?' classic':''));
    const add=(id,group)=>{
      const x=button('',()=>{selected=selected===id?null:id;redraw()},'tile'+(selected===id?' picked':'')+(id===b.drawn||id===b.taken?' fresh':''));
      x.dataset.tile=id;x.append(token(id,b.okey));
      if(group>=0)x.style.setProperty('--stripe',['#ed8655','#43b6a9','#8875e5','#eb629e'][group%4]);
      rack.append(x);
    };
    plan.melds.forEach((g,idx)=>g.tiles.forEach(id=>add(id,idx)));
    for(const id of [...plan.leftover].sort((a,b)=>a-b))add(id,-1);
    board.append(sorter,rack);box.append(board);
    const actions=div('b-actions');
    const addAction=(label,type,args={},disabled=false,cls='soft')=>actions.append(button(label,()=>send(type,args),cls,disabled));
    if(mine){
      if(a.showIndicator)addAction('Gösterge','showIndicator');
      if(a.returnDiscard)addAction('Geri ver','returnDiscard');
      if(a.pass)addAction('Pas','pass');
      if(!classic&&a.meld){
        const pick=BoardGames.proposal(h,b.okey,pair,!opened,a.requiredPoints||101);
        const legal=pick.opens&&pick.melds.length>0;
        actions.append(button(opened?'Per ekle':pair?'Çift aç':'Seri aç',()=>{
          if(!legal){toast(opened?'Açılabilir yeni per yok.':pair?'Açmak için 5 çift gerekiyor.':'Açmak için '+(a.requiredPoints||101)+' puan gerekiyor.');return}
          send('meld',{melds:pick.melds});
        },'soft'));
      }
      if(!classic&&selected!=null){
        for(const [type,label,list] of [['layOff','İşle',a.layOff&&O.okey101.findLayoffs(h,b.table,b.okey)],['swapOkey','Okeyi al',a.swapOkey&&O.okey101.findOkeySwaps(h,b.table,b.okey)]]){
          const valid=list&&list.filter(x=>x.tile===selected);
          if(!valid?.length)continue;
          const apply=x=>send(type,{tile:x.tile,meld:x.meld});
          actions.append(button(label,()=>valid.length===1?apply(valid[0]):ask('Per seç',valid.map(x=>[b.table.find(g=>g.id===x.meld).tiles.map(j=>O.tileFace(j).number||'✦').join(' · '),()=>apply(x)])),'soft'));
        }
      }
      if(classic&&a.finish&&h.length===15){
        const wins=O.classic.findWinningDiscards(h,b.okey);
        if(wins.length)addAction('Bitir','finish',{tile:(wins.find(w=>w.tile===selected)||wins[0]).tile},false,'');
      }
      if(a.discard)addAction('Taş at','discard',{tile:selected},selected==null,'throw');
    }
    if(!actions.children.length)actions.append(element('small',mine?'Ortadan ya da soldan taş çek.':'Sıranı beklerken taşlarını dizebilirsin.'));
    box.append(actions);
  }
  const twist=([x,y],turns)=>{
    for(let i=0;i<turns;i++)[x,y]=[14-y,x];
    return [x,y];
  };
  const track=Object.keys(colors).flatMap((_,i)=>[[1,6],[2,6],[3,6],[4,6],[5,6],[6,5],[6,4],[6,3],[6,2],[6,1],[6,0],[7,0],[8,0]].map(p=>twist(p,i)));
  function ludo(b,box,i,mine){
    const map=div('ludo-map');
    const place=(node,[x,y],color)=>{
      node.style.left=x*100/15+'%';node.style.top=y*100/15+'%';
      if(color)node.style.setProperty('--team',colors[color]);
      map.append(node);return node;
    };
    const corner=[[0,0],[9,0],[9,9],[0,9]];
    const team=Object.keys(colors);
    team.forEach((color,j)=>{
      const pen=place(div('base'+(b.colors.includes(color)?'':' idle')),corner[j],color);
      for(let k=0;k<4;k++)pen.append(div('hole'));
      for(let p=1;p<=5;p++)place(div('cell lane'),twist([p,7],j),color);
    });
    track.forEach((xy,k)=>{
      const color=team[k/13];
      place(div('cell'+(color?' lane':''),color?'★':L.isSafeSquare(k)?'✧':''),xy,color);
    });
    place(div('goal'),[6,6]);
    const byPlace=new Map();
    b.pieces.forEach((pieces,j)=>{
      const color=b.colors[j],index=team.indexOf(color);
      pieces.forEach((p,k)=>{
        let xy;
        if(p<0)xy=[corner[index][0]+1.42+2.13*(k%2),corner[index][1]+1.42+2.13*(k>>1)];
        else if(p===56)xy=twist([6.35,7],index);
        else xy=p>=51?twist([p-50,7],index):track[L.progressToAbsolute(color,p)];
        const key=xy.join();
        if(!byPlace.has(key))byPlace.set(key,[]);
        byPlace.get(key).push({xy,j,k,color,p});
      });
    });
    for(const items of byPlace.values())items.forEach(({xy,j,k,color,p},index)=>{
      const legal=mine&&i===j&&b.legal.some(v=>v.tokenId===k);
      const pawn=button('',()=>command('pawn',k),'pawn'+(legal?' can':'')+(p<0?' yard':''),!legal);
      pawn.setAttribute('aria-label',names[color]+' piyon '+(k+1));
      if(items.length>1){
        const angle=2*Math.PI*index/items.length;
        xy=[xy[0]+.26*Math.cos(angle),xy[1]+.24*Math.sin(angle)];
        pawn.classList.add('stacked');
      }
      if(legal)pawn.dataset.id=k;
      place(pawn,xy,color);
    });
    box.append(map);
    const row=div('b-actions ludo-actions');
    const roll=button('',()=>command('roll'), 'roll',!mine||b.phase!=='awaiting_roll');
    const die=div('die');
    for(let k=0;k<9;k++)die.append(div([[],[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]][b.die||1].includes(k)?'pip':''));
    roll.append(die,element('span',mine&&b.phase==='awaiting_move'?'Piyon seç':mine?'Zar at':names[b.colors[sTurn(b)]]+' oynuyor'));
    row.append(roll);
    if(mine&&b.phase==='awaiting_move'){
      for(const move of b.legal)row.append(button(move.tokenId+1,()=>command('pawn',move.tokenId),'soft num'));
    }else row.append(element('small','Sen · '+names[b.colors[i]]));
    box.append(row);
  }
  function sTurn(b){return Math.min(b.colors.length-1,view.round)}
  // Original chess silhouettes, with fixed geometry on devices without a chess font.
  const shapes={
    p:'M15 34Q21 26 19 21A8 8 0 1 1 29 21Q27 26 33 34Z',
    n:'M12 34C22 25 21 22 21 19L11 25 6 20 15 9 14 4 21 7 25 3C38 11 34 25 37 34ZM18 14h1',
    r:'M13 34L15 19 10 15V6H16V11H21V6H27V11H32V6H38V15L33 19 35 34ZM15 19H33',
    b:'M11 34Q16 29 19 26C5 18 20 10 24 4L28 9 22 17 30 11Q42 21 29 26L37 34ZM18 26H30',
    q:'M13 34L6 12 16 21 15 8 22 19 24 5 27 19 34 8 33 21 42 12 35 34ZM13 30H35',
    k:'M14 34Q4 20 10 16Q15 12 24 21Q32 12 38 16Q44 20 34 34ZM24 4V23M18 9H30M13 30Q24 26 35 30'
  };
  function piece(code){
    const ns='http://www.w3.org/2000/svg',svg=document.createElementNS(ns,'svg');
    svg.setAttribute('viewBox','0 0 48 48');
    svg.classList.add(code[0]==='w'?'ivory':'ebony');
    const path=document.createElementNS(ns,'path');
    path.setAttribute('d',shapes[code[1]]+'M12 35H36L40 42H8Z');
    svg.append(path);return svg;
  }
  function chess(b,box,i,mine){
    const map=div('chess-map');
    const squares=[];
    function sync(){
      for(const [sq,code,x] of squares){
        x.classList.toggle('chosen',pickFrom===sq);
        x.classList.toggle('target',!!pickFrom&&b.legal.some(m=>m.startsWith(pickFrom+sq)));
        x.classList.toggle('capture',!!code);
      }
    }
    const choose=sq=>{
      if(!mine)return;
      const moves=pickFrom?b.legal.filter(m=>m.startsWith(pickFrom+sq)):[];
      if(moves.length>1){
        const n={q:'Vezir',r:'Kale',b:'Fil',n:'At'};
        const turn=view.n;
        ask('Piyonu terfi ettir',moves.map(m=>[n[m[4]],()=>{if(turn===view.n)command('piece',m)}]));
      }else if(moves.length)command('piece',moves[0]);
      else{pickFrom=pickFrom!==sq&&b.legal.some(m=>m.startsWith(sq))?sq:'';sync()}
    };
    for(let k=0;k<64;k++){
      const idx=i?63-k:k,code=b.position[idx],rank=8-(idx>>3),file='abcdefgh'[idx%8];
      const sq=file+rank;
      const cell=button('',()=>choose(sq),'square'+((rank+idx%8)%2?' dark':'')+(b.last?.includes(sq)?' last':'')+(b.check&&code===(view.round?'bk':'wk')?' danger':''));
      cell.dataset.square=sq;cell.setAttribute('aria-label',sq);
      if(k%8===0)cell.append(element('small',rank,'rank'));
      if(k>=56)cell.append(element('small',file,'file'));
      if(code)cell.append(piece(code));
      map.append(cell);squares.push([sq,code,cell]);
    }
    box.append(map);
    const footer=div('b-actions');
    footer.append(element('small',b.number+'. hamle   ·   '+(b.last?b.last.slice(0,2)+' → '+b.last.slice(2,4):'Beyaz başlar')));
    footer.append(element('b',i?'Siyah':'Beyaz'));
    box.append(footer);
  }
  return {draw,reset,lobby};
})();
