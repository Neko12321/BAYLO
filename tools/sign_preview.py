"""Personalize BAYLO's Android preview with only the Firebase client identifiers.
All files for signing stay outside the public repository and CI. Run with -h.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile
import zipfile

PACKAGE = 'com.baylo.social'
CLIENT = 'assets/baylo-firebase-client.json'
APKSIG_SHA256 = 'c070ed1394629d74641aa0906f60b2ffa1ee77e6366a1f93437f59717b1aeb89'


def require(check, message):
    if not check:
        raise ValueError(message)


def read_client(path, certificate, email_only):
    data = json.loads(path.read_text(encoding='utf-8-sig'))
    require(not any(k in data for k in ('private_key', 'type', 'client_secret')),
            'Only the Android public client configuration can be used')
    info = data['project_info']
    sender = str(info['project_number'])
    require(sender.isdecimal(), 'Invalid project number')
    choices = [c for c in data['client'] if
               c['client_info']['android_client_info']['package_name'] == PACKAGE]
    require(len(choices) == 1, 'Expected exactly one matching BAYLO client')
    app = choices[0]
    client = {
        'package': PACKAGE, 'app_id': app['client_info']['mobilesdk_app_id'],
        'project_id': info['project_id'], 'sender_id': sender,
        'api_key': app['api_key'][0]['current_key'],
    }
    require(re.fullmatch('1:' + sender + ':android:[0-9a-f]+',client['app_id']),
            'Unexpected mobile app id')
    require(re.fullmatch(r'[a-z][a-z0-9-]{4,28}[a-z0-9]',client['project_id']),
            'Unexpected project id')
    require(re.fullmatch(r'AIza[\w-]{35}',client['api_key']), 'Invalid client key')
    if not email_only:
        oauth = app.get('oauth_client', [])
        web = [i['client_id'] for i in oauth if i.get('client_type') == 3]
        native = [i['android_info'] for i in oauth if i.get('client_type') == 1]
        require(any(c.get('package_name') == PACKAGE and
                    c.get('certificate_hash', '').lower().replace(':','') == certificate
                    for c in native), 'OAuth registration does not match the signing certificate')
        require(len(web) == 1 and re.fullmatch(sender + r'-[\w-]+\.apps\.googleusercontent\.com',web[0]),
                'Refresh the Android client configuration after enabling Google')
        client['web_id'] = web[0]
    return json.dumps(client, separators=(',',':')).encode()


def align_entry(header_position, filename, alignment):
    gap = -(header_position + 30 + len(filename.encode('utf8'))) % alignment
    if not gap:
        return b''
    while gap < 6:
        gap += alignment
    return struct.pack('<HHH', 0xd935, gap-4, alignment) + bytes(gap-6)


def package_apk(base, result, payload):
    with zipfile.ZipFile(base) as original, zipfile.ZipFile(result,'w') as out:
        names=original.namelist()
        require(len(names)==len(set(names)) and CLIENT not in names, 'Not a clean input APK')
        require('assets/baylo/voice.js' in names and 'lib/arm64-v8a/libflutter.so' in names,
                'Expected the BAYLO arm64 Android preview')
        require(any(b'baylo-firebase-client.json' in original.read(n)
                    for n in names if re.fullmatch(r'classes\d*\.dex',n)), 'Missing client loader')
        for item in original.infolist():
            name=item.filename
            if re.match(r'^META-INF/[^/]+\.(RSA|DSA|EC|SF|MF)$',name,re.I):
                continue
            new=zipfile.ZipInfo(name,item.date_time)
            new.compress_type=item.compress_type
            new.external_attr=item.external_attr
            if new.compress_type==zipfile.ZIP_STORED:
                new.extra=align_entry(out.fp.tell(),name,16384 if name.endswith('.so') else 4)
            with original.open(item) as src, out.open(new,'w') as dst:
                shutil.copyfileobj(src,dst)
        out.writestr(CLIENT,payload,compress_type=zipfile.ZIP_DEFLATED)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('apk',type=Path)
    parser.add_argument('google_services',type=Path)
    parser.add_argument('destination',type=Path)
    parser.add_argument('--jar',type=Path,required=True,help='Android apksig 8.12.1 JAR')
    parser.add_argument('--signing-dir',type=Path,required=True,help='Private folder with preview.p12 and preview.pass')
    parser.add_argument('--email-only',action='store_true',help='Do not enable Google sign-in')
    args=parser.parse_args()
    require(not args.destination.exists(),'Destination exists')
    require(hashlib.sha256(args.jar.read_bytes()).hexdigest()==APKSIG_SHA256, 'apksig checksum mismatch')
    key=args.signing_dir/'preview.p12'
    password=args.signing_dir/'preview.pass'
    cert=subprocess.check_output(['keytool','-exportcert','-alias','androiddebugkey','-keystore',str(key),
                                  '-storepass:file',str(password)])
    fingerprint=hashlib.sha1(cert).hexdigest()
    client=read_client(args.google_services,fingerprint,args.email_only)
    with tempfile.TemporaryDirectory(dir=args.destination.parent) as d:
        unsigned=Path(d)/'unsigned.apk'
        signed=Path(d)/'signed.apk'
        package_apk(args.apk,unsigned,client)
        subprocess.run(['java','-cp',str(args.jar),str(Path(__file__).resolve().parents[1]/'live_audio_room/tools/SignPreview.java'),
                        str(unsigned),str(signed),str(key),str(password)],check=True)
        with zipfile.ZipFile(signed) as z:
            require(z.testzip() is None and z.read(CLIENT)==client,'Invalid signed APK')
            for entry in z.infolist():
                if entry.compress_type != zipfile.ZIP_STORED:
                    continue
                z.fp.seek(entry.header_offset+26)
                n1,n2=struct.unpack('<HH',z.fp.read(4))
                align=16384 if entry.filename.endswith('.so') else 4
                require((entry.header_offset+30+n1+n2)%align==0,'Zip alignment error')
        signed.rename(args.destination)
    print('Android certificate SHA-1:',fingerprint)
    print('APK SHA-256:',hashlib.sha256(args.destination.read_bytes()).hexdigest())


if __name__=='__main__':
    main()
