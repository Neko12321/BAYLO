// Two separate browser contexts, real RTCPeerConnections, synthetic microphones.
// The loopback broker is used only for testing, never packaged into Android.
const {chromium}=require('../build/party-deps/node_modules/playwright-core');
const {PeerServer}=require('../build/party-deps/node_modules/peer');
const fs=require('node:fs'),http=require('node:http'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const root='android/app/src/main/assets/baylo/';
const fatal=[];
const httpd=http.createServer((req,res)=>{
  if(req.url==="/favicon.ico"){res.writeHead(204);res.end();return;}
  if(!/^\/[a-z0-9_.-]+$/.test(req.url)||!fs.existsSync(root+req.url.slice(1))){
    res.writeHead(404);res.end();return;
  }
  let bytes=fs.readFileSync(root+req.url.slice(1));
  const ext=req.url.split('.').pop();
  if(ext==='html')bytes=bytes.toString().replace('https://0.peerjs.com wss://0.peerjs.com','http://127.0.0.1:9123 ws://127.0.0.1:9123');
  if(req.url==='/voice.js')bytes=bytes.toString().replace('secure:true,debug:0',
    "host:'127.0.0.1',port:9123,path:'/party',secure:false,config:{iceServers:[]},debug:1");
  res.writeHead(200,{'Content-Type':{html:'text/html',js:'application/javascript',css:'text/css',webp:'image/webp'}[ext]});
  res.end(bytes);
});
async function until(page,check) {
  const until=Date.now()+14000;
  while(Date.now()<until){
    if(await page.evaluate(check))return;
    await new Promise(resolve=>setTimeout(resolve,100));
  }
  throw Error('Timeout: '+check.toString().slice(0,120));
}
async function run(){
  PeerServer({port:9123,host:'127.0.0.1',path:'/party'});
  await new Promise(resolve=>httpd.listen(9124,'127.0.0.1',resolve));
  const executablePath=execFileSync('sh',['-c','command -v google-chrome || command -v chromium'],{encoding:'utf8'}).trim();
  const browser=await chromium.launch({executablePath,headless:true,args:[
    '--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream','--autoplay-policy=no-user-gesture-required',
    '--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']});
  async function open(name,code,game='draw',practice='0'){
    const page=await browser.newPage({viewport:{width:390,height:844},deviceScaleFactor:2,permissions:['microphone']});
    page.setDefaultTimeout(14000);
    page.on('pageerror',e=>{console.error('page error',e.message);fatal.push(e.message)});
    page.on('console',msg=>{if(msg.type()==='error')console.log('console',msg.text().slice(0,180))});
    await page.addInitScript(data=>{
      window.Baylo={config:()=>JSON.stringify(data),share:()=>{},copy:()=>{},leave:()=>{},award:()=>{}};
    },{name,code,title:'Oyun gecesi',game,practice,avatar:code?'1':'0'});
    await page.goto('http://127.0.0.1:9124/index.html');
    return page;
  }
  fs.mkdirSync('build/screens',{recursive:true});
  try{
    for(const mode of ['yuzbir','okey','chess','ludo']){
      const p=await open('Oyuncu','',mode,'1');
      await p.waitForSelector('.playing-board #play .b-info');
      assert.equal(await p.evaluate(()=>!!peer||!!stream),false);
      assert.equal(await p.locator('#controls').isVisible(),false);
      assert.equal(await p.locator('.seat').count(),mode==='chess'?2:4);
      await p.screenshot({path:'build/screens/BAYLO-'+mode+'.png'});
      if(mode==='chess'){
        await p.click('[data-square=e2]');await p.click('[data-square=e4]');
        await until(p,()=>view.turn===me&&view.board.number===2);
      }else if(mode==='ludo'){
        await p.click('.roll');
        await until(p,()=>view.board.die>0);
        if(await p.locator('.pawn.can').count()){
          await p.locator('.pawn.can').first().click();
          await until(p,()=>view.board.pieces[0].some(v=>v>=0));
        }
      }else {
        await p.getByText('Çift diz',{exact:true}).click();
        assert.equal(await p.locator('.rack .tile').count(),mode==='okey'?15:22);
        await p.locator('.rack .tile').first().click();
        await p.click('button.throw');
        await until(p,()=>view.board.discards[0]!=null);
      }
      await p.setViewportSize({width:320,height:568});
      assert(await p.evaluate(()=>el('main').scrollWidth<=el('main').clientWidth));
      await p.close();
    }
    console.log('Four offline boards rendered and played at mobile sizes');
    const a=await open('Sahip','');
    await a.waitForSelector('#copy');
    const code=await a.evaluate(()=>document.querySelector('#code').textContent.replaceAll(' ',''));
    const b=await open('Misafir',code);
    await a.getByText('Kabul et',{exact:true}).click();
    await b.waitForSelector('#copy');
    assert.equal(await b.evaluate(()=>!!stream),false);
    await b.getByText('Hazırım',{exact:true}).click();
    await a.getByText('Oyunu başlat',{exact:true}).waitFor();
    await a.click('#mic');
    await until(b,()=>[...document.querySelectorAll('audio')].some(a=>a.srcObject?.getAudioTracks().some(t=>t.readyState==='live')));
    await b.click('#mic');
    for(const page of [a,b]) {
      await until(page,async()=>{
        const c=[...incoming.values()][0]?.call.peerConnection;
        if(!c)return false;
        const stats=await c.getStats();return [...stats.values()].some(r=>r.type==='inbound-rtp'&&r.kind==='audio'&&r.bytesReceived>300);
      });
    }
    await a.screenshot({path:'build/screens/BAYLO-masa.png'});
    console.log('Two-way WebRTC audio packets verified');
    await a.getByText('Oyunu başlat',{exact:true}).click();
    await b.waitForSelector('#board');
    assert.equal(await b.evaluate(()=>view.word),undefined);
    const word=await a.evaluate(()=>view.word);
    const r=await a.locator('#board').boundingBox();
    await a.mouse.move(r.x+15,r.y+25);await a.mouse.down();await a.mouse.move(r.x+90,r.y+95,{steps:7});await a.mouse.up();
    await until(b,()=>boardCache.length>1);
    await b.fill('#text',word);await b.press('#text','Enter');
    await until(b,()=>view.phase==='between');
    await a.evaluate(()=>command('reset'));
    for(const mode of ['yuzbir','okey','ludo','chess']){
      await a.click('[data-mode='+mode+']');
      await b.waitForSelector('[data-mode='+mode+'].chosen');
      await b.getByText('Hazırım',{exact:true}).click();
      await a.getByText('Oyunu başlat',{exact:true}).click();
      await b.waitForSelector('.b-info');
      if(mode==='yuzbir'||mode==='okey'){
        const hands=await Promise.all([a,b].map(p=>p.evaluate(()=>view.board.rack)));
        assert(!hands[0].some(id=>hands[1].includes(id)));
        await a.locator('.rack .tile').first().click();
        await a.click('button.throw');
        await b.click('button.pile:not(.discard)');
        await until(b,()=>view.board.rack.length===view.board.counts[0]+1);
        await b.locator('.rack .tile').first().click();await b.click('button.throw');
        await until(a,()=>view.turn===me);
      }else if(mode==='ludo'){
        await a.click('.roll');
        await until(b,()=>view.board.die>0);
      }else{
        for(const [p,src,dst] of [[a,'e2','e4'],[b,'e7','e5']]){
          await until(p,()=>view.turn===me);
          await p.click('[data-square='+src+']');await p.click('[data-square='+dst+']');
        }
        await until(a,()=>view.board.last==='e7e5');
      }
      assert(await b.evaluate(()=>[...incoming.values()].some(x=>x.call.peerConnection.connectionState==='connected')));
      await a.evaluate(()=>command('reset'));
      await b.waitForSelector('.menu');
    }
    console.log('All four boards replicated between peers with audio active');
    await b.evaluate(()=>window.muteForBackground());
    await until(a,()=>incoming.size===0);
    assert.equal(await b.evaluate(()=>!!stream),false);
    await b.evaluate(()=>window.stopParty());
    await until(a,()=>view.players.length===1 && view.phase==='lobby');
    assert.deepEqual(fatal,[]);
    console.log('Host approval, drawing, private word, correct guess, mute and exit verified');
  } finally {await browser.close()}
}
run().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)});
