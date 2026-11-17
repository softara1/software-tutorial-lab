import os,time,json,threading,traceback,hashlib,subprocess
from pathlib import Path
from PIL import ImageGrab
from pywinauto import Application,Desktop
out=Path('evidence');out.mkdir(exist_ok=True)
log=[];stop=False

def snap(name):
    im=ImageGrab.grab();im.save(out/(name+'.png'));return im

def record():
    for n in range(240):
        if stop:break
        try:ImageGrab.grab().save(out/('frame-%04d.png'%n))
        except Exception as e:log.append(str(e));break
        time.sleep(.5)

def windows():
    return [{'title':w.window_text(),'class':w.class_name(),'pid':w.process_id(),'rect':str(w.rectangle()),'buttons':[{'text':b.window_text(),'id':b.control_id(),'enabled':b.is_enabled(),'rect':str(b.rectangle())} for b in w.descendants(class_name='Button')]} for w in Desktop(backend='win32').windows() if w.is_visible()]
try:
    # Turn protection ON, never off. Refuse third-party execution if it stays off.
    ps='Set-MpPreference -DisableRealtimeMonitoring $false; Start-Sleep -Seconds 2; Get-MpComputerStatus | Select AMServiceEnabled,AntivirusEnabled,RealTimeProtectionEnabled | ConvertTo-Json'
    r=subprocess.run(['powershell','-NoProfile','-Command',ps],capture_output=True,text=True)
    (out/'protection-enable-result.txt').write_text(r.stdout+'\n'+r.stderr,encoding='utf-8')
    protection=json.loads(r.stdout[r.stdout.find('{'):]);log.append({'protection_preflight':protection})
    assert protection.get('RealTimeProtectionEnabled') is True,'Real-time protection could not be enabled. Stopped before installer.'
    exe=Path('7-Zip-26.06.exe').resolve()
    assert hashlib.sha256(exe.read_bytes()).hexdigest()=='7ceeecc3eb2768b5663678df7ffec5ab40f8ed2da532e766d68460cd36fa9167'
    candidates=[Path('C:/Program Files/7-Zip/7zFM.exe'),Path('C:/Program Files (x86)/7-Zip/7zFM.exe')]
    log.append({'baseline_files':[{'path':str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in candidates if p.exists()]})
    # Minimize only the existing console window, leaving its contents untouched.
    for w in Desktop(backend='win32').windows():
        if w.class_name()=='CASCADIA_HOSTING_WINDOW_CLASS':w.minimize()
    snap('00-desktop');thread=threading.Thread(target=record);thread.start()
    app=Application(backend='win32').start('"'+str(exe)+'"');time.sleep(3)
    w=app.top_window();w.set_focus();snap('01-welcome');log.append({'stage':'welcome','windows':windows()})
    # Click only Next, grounded in the real first-run screenshot.
    w.click_input(coords=(368,367));time.sleep(2);snap('02-next-step');log.append({'stage':'after_next','windows':windows()})
    try:
        ui=Desktop(backend='uia').window(title='7-Zip 26.06')
        log.append({'uia_controls':[{'text':c.window_text(),'type':c.element_info.control_type,'id':c.element_info.automation_id,'rect':str(c.rectangle())} for c in ui.descendants()]})
    except Exception as e:log.append({'uia_error':str(e)})
except Exception:log.append({'error':traceback.format_exc()})
finally:
    stop=True
    if 'thread' in globals():thread.join(3)
    (out/'execution-log.json').write_text(json.dumps(log,indent=2,ensure_ascii=False),encoding='utf-8')
