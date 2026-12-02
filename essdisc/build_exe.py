import json,os,hashlib,urllib.request,shutil,subprocess,sys
progs=json.load(open('programs.json',encoding='utf8'))
D='pkg'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D+'/Programs'); os.makedirs(D+'/fonts')
shutil.copy('Cairo.ttf',D+'/fonts/Cairo.ttf')
good=[]
import base64
def get(url,path):
    req=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'})
    with urllib.request.urlopen(req,timeout=600) as r, open(path,'wb') as f: shutil.copyfileobj(r,f)
for p in progs:
    if p['mode']=='b':
        p['kind']='msi' if p['file'].lower().endswith('.msi') else p.get('kind','exe')
        path=f"{D}/Programs/{p['file']}"
        get(p['url'],path)
        b=open(path,'rb').read()
        if b[:2]!=b'MZ' and b[:4]!=bytes.fromhex('d0cf11e0'): sys.exit('NOT INSTALLER '+p['id'])
        p['sha256']=hashlib.sha256(b).hexdigest(); p['size']=len(b); del b
        print('OK',p['id'],p['size'])
    elif p['mode']=='o':
        req=urllib.request.Request(p['url'],headers={'User-Agent':'Mozilla/5.0'})
        with urllib.request.urlopen(req,timeout=120) as r:
            p['size']=int(r.headers.get('Content-Length') or 0); print('ONLINE OK',p['id'],r.status,p['size'])
    else:
        p['size']=0
    good.append(p)
json.dump(good,open(D+'/Programs/programs-info.json','w',encoding='utf8'),ensure_ascii=False,indent=1)
data=json.dumps([{'n':p['name'],'d':p['desc'],'v':p['version'],'l':p['license'],'s':p['site'],'f':p.get('file',''),'a':base64.b64encode(p['silent'].encode('utf16-le')).decode() if False else p['silent'],'z':round(p['size']/1048576),'m':p['mode'],'k':p.get('kind','exe'),'u':p['url'] if p['mode']!='b' else '','pu':p.get('pu',0),'id':p['id']} for p in good],ensure_ascii=False)
html=open('hta_template.html',encoding='utf8').read().replace('__DATA__',data)
open(D+'/Start.hta','w',encoding='utf8').write(html)
open(D+'/README.txt','w',encoding='utf8').write("أسطوانة البرامج الأساسية - النسخة الأولى | فريق سوفتارا\nبرامج مجانية ومفتوحة الرخصة من مواقعها الرسمية. لا كراك ولا ملفات تفعيل.\nبصمات SHA-256 في Programs\\programs-info.json\n",)
shutil.copy('online.ps1',D+'/online.ps1'); shutil.copy('softara.ico',D+'/Softara.ico')
# single exe: 7-Zip SFX + config + archive
sz=r'C:\Program Files\7-Zip'
if os.path.exists('arc.7z'): os.remove('arc.7z')
subprocess.check_call([sz+r'\7z.exe','a','-t7z','-m0=lzma','-mx=3','-md=16m','-mmt=on','..\\arc.7z','*'],cwd=D)
import struct,glob
csc=glob.glob(r'C:\Windows\Microsoft.NET\Framework64\v4*\csc.exe')[0]
subprocess.check_call([csc,'/nologo','/target:winexe','/platform:anycpu','/win32icon:softara.ico','/out:stub.exe','/r:System.Windows.Forms.dll','/r:System.Drawing.dll','Stub.cs'])
z7=open('7zr.exe','rb').read(); arc=open('arc.7z','rb').read()
with open('Softara-Essentials.exe','wb') as o:
    o.write(open('stub.exe','rb').read()); o.write(z7); o.write(arc); o.write(struct.pack('<qq',len(z7),len(arc))+b'SOFT')
print('exe',os.path.getsize('Softara-Essentials.exe'))
