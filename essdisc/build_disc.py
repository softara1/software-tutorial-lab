import json,os,hashlib,urllib.request,shutil,sys,subprocess
progs=json.load(open('programs.json',encoding='utf8'))
D='disc'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D+'/Programs'); os.makedirs(D+'/fonts')
shutil.copy('Cairo.ttf',D+'/fonts/Cairo.ttf')
rep=[]
for p in progs:
    path=f"{D}/Programs/{p['file']}"
    req=urllib.request.Request(p['url'],headers={'User-Agent':'Mozilla/5.0'})
    try:
        with urllib.request.urlopen(req,timeout=300) as r, open(path,'wb') as f: shutil.copyfileobj(r,f)
    except Exception as e:
        print('FAIL',p['id'],e); p['ok']=False; continue
    b=open(path,'rb').read()
    if b[:2]!=b'MZ' and b[:4]!=bytes.fromhex('d0cf11e0'): print('NOT INSTALLER',p['id'],b[:20]); os.remove(path); p['ok']=False; continue
    p['sha256']=hashlib.sha256(b).hexdigest(); p['size']=len(b); p['ok']=True
    print('OK',p['id'],p['size'],p['sha256'][:12])
good=[p for p in progs if p.get('ok')]
json.dump(good,open(D+'/Programs/programs-info.json','w',encoding='utf8'),ensure_ascii=False,indent=1)
def mb(n): return f"{n/1048576:.0f}"
cards=''
for i,p in enumerate(good):
    cards+=f"""<div class="card"><div class="nm"><bdi dir="ltr" style="unicode-bidi:isolate">{p['name']}</bdi></div><div class="ds">{p['desc']}</div>
<div class="mt">الإصدار: <bdi dir="ltr">{p['version']}</bdi></div><div class="mt">الرخصة: <bdi dir="ltr">{p['license']}</bdi> &nbsp;|&nbsp; الحجم: <bdi dir="ltr">{mb(p['size'])} MB</bdi></div>
<div class="bt"><a class="in" href="#" onclick="inst({i});return false">تثبيت</a><a class="ws" href="#" onclick="web({i});return false">الموقع الرسمي</a></div></div>\n"""
js=json.dumps([[p['file'],p['site']] for p in good])
html=f"""<html><head><meta http-equiv="x-ua-compatible" content="ie=edge"><meta charset="utf-8">
<title>أسطوانة البرامج الأساسية - فريق سوفتارا</title>
<HTA:APPLICATION ID="s" APPLICATIONNAME="Softara Essentials" BORDER="thin" CAPTION="yes" SCROLL="yes" SINGLEINSTANCE="yes" MAXIMIZEBUTTON="yes" WINDOWSTATE="normal"/>
<style>@font-face{{font-family:Cairo;src:url(fonts/Cairo.ttf)}}
body{{margin:0;background:#eef3fb;font-family:Cairo,Tahoma,Arial;direction:rtl;color:#10264d}}
.hd{{background:#1f5fa8;color:#fff;padding:22px 30px;border-bottom:4px solid #c9d3e0}}
.hd h1{{margin:0;font-size:28px}}.hd p{{margin:6px 0 0;font-size:15px;color:#dbe7f7}}
.wrap{{padding:18px 24px;overflow:hidden}}
.card{{float:right;width:30%;margin:0 1.5% 16px;background:#fff;border:1px solid #c9d3e0;border-top:4px solid #1f5fa8;padding:14px;height:200px;box-sizing:border-box;border-radius:6px}}
.nm{{font-size:19px;font-weight:bold;color:#1f5fa8}}.ds{{font-size:14px;margin:4px 0;height:42px}}.mt{{font-size:12px;color:#5a6b86}}
.bt{{margin-top:10px}}a{{text-decoration:none;font-size:14px;padding:5px 16px;border-radius:4px;margin-left:8px}}
.in{{background:#1f5fa8;color:#fff}}.ws{{background:#e3eaf5;color:#1f5fa8}}
.ft{{clear:both;text-align:center;padding:16px;color:#5a6b86;font-size:13px;border-top:1px solid #c9d3e0}}
.ft a{{color:#1f5fa8;padding:0;margin:0}}</style>
<script>try{{window.moveTo(0,0);window.resizeTo(screen.availWidth,screen.availHeight);}}catch(e){{}}var L={js};
function base(){{return unescape(location.pathname).replace(/\\\\/g,'/').replace(/^\\//,'').replace(/\\/[^\\/]*$/,'').replace(/\\//g,'\\\\');}}
function inst(i){{var f=base()+'\\\\Programs\\\\'+L[i][0];var sh=new ActiveXObject('WScript.Shell');
 if(/\\.msi$/i.test(f))sh.Run('msiexec /i "'+f+'"');else sh.Run('"'+f+'"');}}
function web(i){{new ActiveXObject('WScript.Shell').Run(L[i][1]);}}
function site(){{new ActiveXObject('WScript.Shell').Run('https://softara.yoo7.com/');}}</script></head>
<body><div class="hd"><h1>أسطوانة البرامج الأساسية بعد الفورمات</h1><p>برامج مجانية ومفتوحة المصدر من مواقعها الرسمية، النسخة الأولى | فريق سوفتارا</p></div>
<div class="wrap">{cards}</div>
<div class="ft">كل البرامج على الأسطوانة مجانية ومفتوحة الرخصة وتخص أصحابها، وأصلها من المواقع الرسمية (بصمات الملفات في Programs\\programs-info.json).<br>
إعداد ونشر: <a href="#" onclick="site();return false">فريق سوفتارا</a> | https://softara.yoo7.com/</div></body></html>"""
open(D+'/Start.hta','w',encoding='utf8').write(html)
open(D+'/autorun.inf','w').write("[autorun]\nopen=mshta.exe Start.hta\nlabel=Softara Essentials\n")
readme="أسطوانة البرامج الأساسية - النسخة الأولى\nإعداد: فريق سوفتارا  https://softara.yoo7.com/\n\nافتح الملف Start.hta (انقر مرتين) واختر البرنامج ثم تثبيت.\nكل برنامج مجاني ومفتوح الرخصة وأصله من موقعه الرسمي. لا يوجد على الأسطوانة أي كراك أو ملف تفعيل.\nبصمات SHA-256 للملفات في Programs\\programs-info.json\n"
open(D+'/README.txt','w',encoding='utf8').write(readme)
print('built',len(good),'programs')
