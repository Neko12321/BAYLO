import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const root = path.resolve('playaural');
const mobile = path.join(root, 'mobile_client');
const expected = 'afde6699cfc0338ba89fb05cf00c2e7301bada29';
const revision = execFileSync('git', ['-C', root, 'rev-parse', 'HEAD'], {encoding: 'utf8'}).trim();
if (revision !== expected) throw new Error('Unexpected upstream revision');
const appPath = path.join(mobile, 'app.json');
const config = JSON.parse(fs.readFileSync(appPath, 'utf8'));
config.expo.name = 'BAYLO';
config.expo.slug = 'baylo';
config.expo.android.package = 'com.baylo.play';
config.expo.ios.bundleIdentifier = 'com.baylo.play';
delete config.expo.extra?.eas;
fs.writeFileSync(appPath, JSON.stringify(config, null, 2) + '\n');
const uiPath = path.join(mobile, 'src/app/PlayAuralApp.tsx');
let ui = fs.readFileSync(uiPath, 'utf8');
function replaceExact(from, to) {
  if (!ui.includes(from)) throw new Error('Unexpected upstream source: ' + from);
  ui = ui.replaceAll(from, to);
}
replaceExact('const DEFAULT_SERVER_URL = "wss://playaural.ddt.one:443";', 'const DEFAULT_SERVER_URL = "wss://baylo.invalid";');
replaceExact('<StatusBar style="light" />', '<StatusBar style="dark" />');
replaceExact('placeholderTextColor="#b8c7d1"', 'placeholderTextColor="#667085"');
const palette = {
  '#0b0f14':'#ffffff',
  '#18212b':'#ffffff',
  '#0f141a':'#f8fafc',
  '#173044':'#e7efff',
  '#8fe5ff':'#3661be',
  '#3a4a5a':'#cfd6e0',
  '#5a6b7b':'#8b98a9',
  '#d0dae2':'#475569',
  '#e4edf4':'#263345',
  '#c6d3dc':'#475569',
  '#d8e0e6':'#263345'
};
for (const [from,to] of Object.entries(palette)) replaceExact(from,to);
for (const name of ['nativeSelfVoicingToggleText','input','panelTitle','menuText']) {
  const pattern = new RegExp('(' + name + ': \\{[\\s\\S]*?color: )"#f6f7fb"');
  if (!pattern.test(ui)) throw new Error('Unexpected style: ' + name);
  ui = ui.replace(pattern, '$1"#172033"');
}
fs.writeFileSync(uiPath, ui);
for (const locale of fs.readdirSync(path.join(mobile,'locales'))) {
  const file = path.join(mobile,'locales',locale,'client.json');
  if (!fs.existsSync(file)) continue;
  const strings = JSON.parse(fs.readFileSync(file,'utf8'));
  if ('app-title' in strings) strings['app-title'] = 'BAYLO';
  fs.writeFileSync(file, JSON.stringify(strings,null,2)+'\n');
}
// Preview only: remove all unreviewed upstream sound bytes. Generate original
// silent placeholder audio, keeping the expected paths for compilation.
const temp = fs.mkdtempSync(path.join(process.env.RUNNER_TEMP || '/tmp','baylo-audio-'));
for (const ext of ['ogg','wav']) {
  const args = ['-hide_banner','-loglevel','error','-y','-f','lavfi','-i','anullsrc=r=44100:cl=mono','-t','0.15'];
  if (ext === 'ogg') args.push('-c:a','libvorbis');
  execFileSync('ffmpeg',[...args,path.join(temp,'silence.'+ext)]);
}
let replaced = 0;
function sanitize(dir) {
  for (const item of fs.readdirSync(dir,{withFileTypes:true})) {
    const file=path.join(dir,item.name);
    if (item.isDirectory()) sanitize(file);
    else if (item.isFile() && /\.(ogg|wav)$/i.test(item.name)) {
      fs.copyFileSync(path.join(temp,'silence.'+item.name.split('.').pop().toLowerCase()),file);
      replaced++;
    } else if (item.isFile() && item.name !== 'version.txt') {
      throw new Error('Unexpected audio asset: '+file);
    }
  }
}
sanitize(path.join(mobile,'sounds'));
if (!replaced) throw new Error('No audio placeholders created');
console.log('BAYLO preview branding applied; replaced '+replaced+' audio files with generated silence.');
