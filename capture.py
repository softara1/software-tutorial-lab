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
    w.child_window(title='Install the regular version',class_name='Button').check_by_click()
    w.child_window(control_id=1,class_name='Button').click_input();time.sleep(1)
    target=Path('C:/TutorialTrial/7-Zip')
    completed=False
    for step in range(10):
        ws=[x for x in Desktop(backend='win32').windows() if x.is_visible() and '7-Zip 26.06' in x.window_text()]
        if not ws:break
        w=app.window(handle=ws[0].handle);w.set_focus();snap('wizard-%02d'%step)
        ui=Desktop(backend='uia').window(handle=w.handle)
        controls=[{'text':c.window_text(),'type':c.element_info.control_type,'id':c.element_info.automation_id} for c in ui.descendants()]
        log.append({'wizard_step':step,'controls':controls})
        text=' '.join(c['text'] for c in controls).lower()
        if 'destination' in text or 'install to' in text or 'installation folder' in text or 'choose install location' in text:
            edits=w.descendants(class_name='Edit')
            if len(edits)!=1:break
            edits[0].set_edit_text(str(target));snap('destination-selected')
            w.child_window(control_id=1,class_name='Button').click_input();time.sleep(2)
        elif 'ready to install' in text or 'ready to begin' in text:
            w.child_window(control_id=1,class_name='Button').click_input();time.sleep(7)
        elif 'completing' in text or 'successfully installed' in text or 'installation complete' in text:
            snap('installation-complete');completed=True;break
        elif 'installing' in text or 'extracting' in text:
            time.sleep(5)
        else:break
    log.append({'completion_page_seen':completed,'target_exists':(target/'7zFM.exe').exists()})
    if completed and (target/'7zFM.exe').exists():
        w.child_window(control_id=1,class_name='Button').click_input();time.sleep(1)
        fm=target/'7zFM.exe';log.append({'new_install_path':str(fm),'sha256':hashlib.sha256(fm.read_bytes()).hexdigest()})
        app2=Application(backend='win32').start('"'+str(fm)+'"');time.sleep(2);main=app2.top_window();main.set_focus();snap('20-file-manager')
        main.menu_select('Help->About 7-Zip');time.sleep(1);snap('21-about');log.append({'about':windows()});app2.top_window().type_keys('{ENTER}')
        main=app2.window(class_name='7-Zip::FM');main.menu_select('Tools->Options');time.sleep(1);o=app2.top_window();o.child_window(class_name='SysTabControl32').select('Language');time.sleep(1);snap('22-language')
        log.append({'language_controls':[{'class':c.class_name(),'text':c.window_text()} for c in o.descendants()]})
        combos=o.descendants(class_name='ComboBox')
        if len(combos)==1:
            log.append({'languages':combos[0].texts()})
            names=combos[0].item_texts();choice=next((v for v in names if 'arabic' in v.lower() or 'العربية' in v),None)
            if choice:
                combos[0].select(choice);snap('23-arabic-selected');o.child_window(title='OK',class_name='Button').click_input();time.sleep(1);snap('24-arabic-interface')
except Exception:log.append({'error':traceback.format_exc()})
finally:
    stop=True
    if 'thread' in globals():thread.join(3)
    (out/'execution-log.json').write_text(json.dumps(log,indent=2,ensure_ascii=False),encoding='utf-8')
