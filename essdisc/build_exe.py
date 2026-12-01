import json,os,hashlib,urllib.request,shutil,subprocess,sys
progs=json.load(open('programs.json',encoding='utf8'))
D='pkg'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D+'/Programs'); os.makedirs(D+'/fonts')
shutil.copy('Cairo.ttf',D+'/fonts/Cairo.ttf')
good=[]
for p in progs:
    path=f"{D}/Programs/{p['file']}"
    req=urllib.request.Request(p['url'],headers={'User-Agent':'Mozilla/5.0'})
    with urllib.request.urlopen(req,timeout=300) as r, open(path,'wb') as f: shutil.copyfileobj(r,f)
    b=open(path,'rb').read()
    if b[:2]!=b'MZ' and b[:4]!=bytes.fromhex('d0cf11e0'): sys.exit('NOT INSTALLER '+p['id'])
    p['sha256']=hashlib.sha256(b).hexdigest(); p['size']=len(b); good.append(p); print('OK',p['id'],p['size'])
json.dump(good,open(D+'/Programs/programs-info.json','w',encoding='utf8'),ensure_ascii=False,indent=1)
data=json.dumps([{'n':p['name'],'d':p['desc'],'v':p['version'],'l':p['license'],'s':p['site'],'f':p['file'],'a':p['silent'],'z':round(p['size']/1048576)} for p in good],ensure_ascii=False)
html=open('hta_template.html',encoding='utf8').read().replace('__DATA__',data)
open(D+'/Start.hta','w',encoding='utf8').write(html)
open(D+'/README.txt','w',encoding='utf8').write("أسطوانة البرامج الأساسية - النسخة الأولى | فريق سوفتارا\nبرامج مجانية ومفتوحة الرخصة من مواقعها الرسمية. لا كراك ولا ملفات تفعيل.\nبصمات SHA-256 في Programs\\programs-info.json\n",)
shutil.copy('launch.vbs',D+'/launch.vbs'); shutil.copy('softara.ico',D+'/Softara.ico')
# single exe: 7-Zip SFX + config + archive
sz=r'C:\Program Files\7-Zip'
if os.path.exists('arc.7z'): os.remove('arc.7z')
subprocess.check_call([sz+r'\7z.exe','a','-t7z','-m0=lzma','-mx=3','-md=16m','-mmt=on','..\\arc.7z','*'],cwd=D)
cfg=';!@Install@!UTF-8!\nTitle="Softara Essentials"\nProgress="yes"\nExtractTitle="أستغفر الله العظيم وأتوب إليه"\nExtractDialogText="أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه\\nجارٍ تجهيز برامج سوفتارا، لحظات من فضلك…"\nExtractCancelText="إلغاء"\nExecuteFile="wscript.exe"\nExecuteParameters="//B //Nologo launch.vbs"\n;!@InstallEnd@!\n'
open('sfx.cfg','w',encoding='utf8',newline='').write(cfg)
subprocess.check_call(['rcedit-x64.exe','7zSD.sfx','--set-icon','softara.ico','--set-version-string','FileDescription','Softara Essentials','--set-version-string','CompanyName','Softara Team']) if os.path.exists('rcedit-x64.exe') else None
with open('Softara-Essentials.exe','wb') as o:
    for f in ('7zSD.sfx','sfx.cfg','arc.7z'): o.write(open(f,'rb').read())
print('exe',os.path.getsize('Softara-Essentials.exe'))
