import os,time,json,threading,traceback,hashlib,subprocess
from pathlib import Path
from PIL import ImageGrab
from pywinauto import Application,Desktop
out=Path('evidence');out.mkdir(exist_ok=True)
log=[];stop=False

def snap(name):
    im=ImageGrab.grab();im.save(out/(name+'.png'));return im

def record():
    n=0
    while not stop and n<240:
        try: ImageGrab.grab().resize((1024,768)).save(out/('frame-%04d.png'%n))
        except Exception as e: log.append(str(e));break
        n+=1;time.sleep(.5)

def windows():
    return [{'title':w.window_text(),'class':w.class_name(),'pid':w.process_id(),'rect':str(w.rectangle()),'buttons':[{'text':b.window_text(),'enabled':b.is_enabled()} for b in w.descendants(class_name='Button')]} for w in Desktop(backend='win32').windows() if w.is_visible()]
try:
    exe=Path('7-Zip-26.06.exe').resolve()
    assert hashlib.sha256(exe.read_bytes()).hexdigest()=='7ceeecc3eb2768b5663678df7ffec5ab40f8ed2da532e766d68460cd36fa9167'
    snap('00-desktop')
    thread=threading.Thread(target=record);thread.start()
    app=Application(backend='win32').start('"'+str(exe)+'"')
    time.sleep(3)
    log.append({'stage':'launched','windows':windows()});snap('01-launch')
    # Proceed through the real installer windows, one observed button at a time.
    for step in range(12):
        ws=[w for w in Desktop(backend='win32').windows() if w.is_visible() and ('7-Zip' in w.window_text() or w.process_id()==app.process)]
        if not ws: break
        w=ws[0];w.set_focus();buttons=w.descendants(class_name='Button')
        log.append({'stage':step,'windows':windows()});snap('step-%02d'%step)
        choices=[]
        for b in buttons:
            text=b.window_text().replace('&','').strip().lower()
            if b.is_enabled() and text in ['ok','next >','next','install','finish','close','далее >','далее','установить','готово','закрыть']:choices.append((text,b))
        if not choices: break
        text,b=choices[0];log.append({'clicked':text});b.click_input();time.sleep(3 if text!='install' else 8)
    log.append({'stage':'after','windows':windows()});snap('10-after-install')
    candidates=[Path(os.environ.get('ProgramFiles','C:/Program Files'))/'7-Zip'/'7zFM.exe',Path('C:/Program Files (x86)/7-Zip/7zFM.exe')]
    fm=next((p for p in candidates if p.exists()),None)
    if fm:
        app2=Application(backend='win32').start('"'+str(fm)+'"');time.sleep(3);w=app2.top_window();w.set_focus();snap('11-file-manager')
        log.append({'installed_path':str(fm),'windows':windows(),'menus':str(w.menu())})
        try:
            w.menu_select('Tools->Options');time.sleep(1);snap('12-options');log.append({'options':windows()})
        except Exception as e:log.append({'options_error':str(e)})
    else:log.append({'installed_path':None})
except Exception:
    log.append({'error':traceback.format_exc()})
finally:
    stop=True
    if 'thread' in globals():thread.join(3)
    (out/'execution-log.json').write_text(json.dumps(log,indent=2,ensure_ascii=False),encoding='utf-8')
