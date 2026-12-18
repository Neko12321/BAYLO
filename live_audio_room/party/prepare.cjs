const fs=require('node:fs'), path=require('node:path'),{execFileSync}=require('node:child_process');
const out='android/app/src/main/assets/baylo';
const dir='build/party-deps';
fs.mkdirSync(dir,{recursive:true});
execFileSync('npm',['install','--ignore-scripts','--no-fund','--no-audit','--no-save','--prefix',dir,'peerjs@1.5.5',
  ...(process.env.BAYLO_BROWSER_TEST?['peer@1.0.2','playwright-core@1.51.1']:[])],{stdio:'inherit'});
fs.mkdirSync(out,{recursive:true});
for(const f of ['index.html','room.css','voice.js','room.js','boards.js','boards-ui.js','boards.css','table.js'])fs.copyFileSync(path.join('party',f),path.join(out,f));
for(const f of ['chess','yuzbir','ludo','okey','penguin','song','mole','bingo','cards','single'])fs.copyFileSync('assets/festival/'+f+'.webp',path.join(out,f+'.webp'));
for(const f of ['engines.js','board-licenses.txt'])fs.copyFileSync('party/vendor/'+f,out+'/'+f);
fs.rmSync(out+'/peerjs.min.js',{force:true});
fs.copyFileSync(dir+'/node_modules/peerjs/dist/peerjs.min.js',out+'/peerjs.js');
fs.copyFileSync(dir+'/node_modules/peerjs/LICENSE',out+'/PeerJS-LICENSE.txt');
