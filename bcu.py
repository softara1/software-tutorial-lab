import os, sys, time, subprocess, hashlib, urllib.request
from PIL import ImageGrab
from pywinauto import Desktop
os.makedirs("evidence/shots", exist_ok=True)
log = open("evidence/steps.txt", "w", encoding="utf-8")
def L(s):
    log.write(s + "\n"); log.flush()
url = "https://github.com/BCUninstaller/Bulk-Crap-Uninstaller/releases/download/v6.3/BCUninstaller_6.3.0_setup.exe"
exp = "d89c81f4dd029b4862fc6261262a4a9851a6948827af3e55d54e9a8c53b13d88"
urllib.request.urlretrieve(url, "setup.exe")
h = hashlib.sha256(open("setup.exe", "rb").read()).hexdigest()
L("sha256 " + h + " match=" + str(h == exp))
if h != exp:
    sys.exit(1)
d = Desktop(backend="uia")
cnt = [0]
def shot(w, tag):
    cnt[0] += 1
    try:
        r = w.rectangle()
        img = ImageGrab.grab(bbox=(max(r.left-6,0), max(r.top-6,0), r.right+6, r.bottom+6))
        img.save(f"evidence/shots/{cnt[0]:02d}-{tag}.png")
    except Exception as e:
        L("shot err " + str(e))
def find(prefixes):
    for w in d.windows():
        t = w.window_text()
        if any(p in t for p in prefixes):
            return w
    return None
def dump(w, name):
    with open(f"evidence/tree-{name}.txt", "w", encoding="utf-8") as f:
        for c in w.descendants():
            try:
                f.write(f"{c.element_info.control_type}|{c.window_text()}|{c.element_info.automation_id}\n")
            except Exception:
                pass
for w in d.windows():
    if "hosted-compute-agent" in w.window_text() or "GitHub" in w.window_text():
        try: w.minimize()
        except Exception as e: L("min err " + str(e))
import traceback
def en(b):
    try:
        return b.is_enabled()
    except Exception:
        return True
try:
    subprocess.Popen(["setup.exe"])
    time.sleep(5)
    for step in range(25):
        w = find(["Select Setup Language", "Setup - BCU", "BCUninstaller 6"])
        if w is None:
            L("no setup window; titles=" + repr([x.window_text() for x in d.windows()]))
            time.sleep(2)
            if step > 8 and os.path.exists(r"C:\Program Files\BCUninstaller\BCUninstaller.exe"):
                break
            continue
        time.sleep(1)
        title = w.window_text()
        shot(w, "setup")
        L(f"step {step}: {title}")
        for r in w.descendants(control_type="RadioButton"):
            if r.window_text().lower().startswith("i accept"):
                r.click_input(); time.sleep(1); shot(w, "setup-accepted")
        clicked = False
        for b in w.descendants(control_type="Button"):
            tx = b.window_text().replace("&", "").strip().lower()
            L("  btn " + tx + " enabled=" + str(en(b)))
            if not clicked and tx in ("ok", "next >", "next", "install", "finish") and en(b):
                b.click_input(); clicked = True
                L("  clicked " + tx)
                if tx == "finish":
                    time.sleep(3)
        if not clicked:
            time.sleep(3)
        time.sleep(3)
        if os.path.exists(r"C:\Program Files\BCUninstaller\BCUninstaller.exe") and find(["Setup - BCU"]) is None:
            break
    time.sleep(5)
    exe = r"C:\Program Files\BCUninstaller\BCUninstaller.exe"
    L("exe exists " + str(os.path.exists(exe)))
    if not os.path.exists(exe):
        sys.exit(0)
    app = find(["Bulk Crap Uninstaller", "BCU"])
    if app is None:
        subprocess.Popen([exe])
        for i in range(30):
            time.sleep(3)
            app = find(["Bulk Crap Uninstaller", "BCU"])
            if app: break
    L("app window: " + (app.window_text() if app else "none"))
    if app:
        try: app.maximize()
        except Exception: pass
        for k in range(100):
            time.sleep(4)
            n = len(app.descendants(control_type="ProgressBar"))
            L(f"wait scan {k}: progressbars={n}")
            if n == 0:
                break
        time.sleep(3)
        shot(app, "main-list")
        dump(app, "main")
        try:
            cb = [c for c in app.descendants(control_type="ComboBox") if c.element_info.automation_id == "comboBoxLanguage"][0]
            cb.expand(); time.sleep(2)
            names = []
            for it in app.descendants(control_type="ListItem"):
                names.append(it.window_text())
            L("language items: " + repr(names[:80]))
            shot(app, "language-list")
            cb.collapse()
            target = [n for n in names if "Saudi Arabia" in n and "Arab" in n] or [n for n in names if "arab" in n.lower()]
            L("arabic candidates: " + repr(target))
            if target:
                cb.select(target[0]); time.sleep(1)
                shot(app, "language-selected")
                ap = [c for c in app.descendants(control_type="Button") if c.element_info.automation_id == "buttonLanguageApply"][0]
                ap.click_input()
                time.sleep(20)
                app2 = None
                for k in range(60):
                    app2 = find(["Bulk Crap", "BCU", "v6.3"]) 
                    if app2 and app2.window_text() != "": break
                    time.sleep(3)
                L("after apply windows: " + repr([w.window_text() for w in d.windows()]))
                if app2 is None or not app2.window_text():
                    subprocess.Popen([exe])
                    L("relaunched exe manually")
                    for k in range(40):
                        time.sleep(3)
                        app2 = find(["Bulk Crap", "BCU", "v6.3"])
                        if app2: break
                    L("after relaunch windows: " + repr([w.window_text() for w in d.windows()]))
                if app2:
                    for k in range(100):
                        time.sleep(4)
                        n2 = len(app2.descendants(control_type="ProgressBar"))
                        L(f"wait scan2 {k}: progressbars={n2}")
                        if n2 == 0 and k > 3:
                            break
                    time.sleep(3)
                    shot(app2, "ar-wizard-1")
                    fb = None
                    def pressbtn(aid):
                        for c in app2.descendants(control_type="Button"):
                            if c.element_info.automation_id == aid:
                                try:
                                    c.invoke(); return True
                                except Exception as e:
                                    try:
                                        c.click_input(); return True
                                    except Exception as e2:
                                        L("press err " + aid + " " + repr(e2))
                        return False
                    for page in range(5):
                        ok = pressbtn("buttonNext"); L(f"wizard next {page}: {ok}")
                        time.sleep(2); shot(app2, f"ar-wizard-p{page+2}")
                    L("wizard finish: " + str(pressbtn("buttonFinish")))
                    time.sleep(3)
                    time.sleep(5)
                    try:
                        from pywinauto import mouse
                        r = app2.rectangle()
                        shot(app2, "ar-popup-before")
                        mouse.click(coords=(r.left + 347, r.top + 494))
                        time.sleep(2)
                        L("popup click at " + repr((r.left, r.top)))
                    except Exception as e:
                        L("popup err " + repr(e))
                    time.sleep(3)
                    try: app2.maximize()
                    except Exception: pass
                    time.sleep(3)
                    shot(app2, "arabic-main")
                    dump(app2, "arabic-main")
                    try:
                        item = [c for c in app2.descendants(control_type="ListItem") if c.window_text().startswith("7-Zip 26")][0]
                        def issel():
                            try:
                                return bool(item.iface_selection_item.CurrentIsSelected)
                            except Exception as e:
                                L("issel err " + repr(e)); return None
                        L("item rect " + repr(item.rectangle()) + " selected0=" + repr(issel()))
                        okSel = False; vals = []
                        for meth in ("subitem", "select", "click", "keys"):
                            try:
                                if meth == "subitem":
                                    sub = [c for c in item.descendants() if c.element_info.automation_id == "ListViewSubItem-0"]
                                    (sub[0] if sub else item).click_input()
                                elif meth == "select":
                                    item.iface_selection_item.Select()
                                elif meth == "click":
                                    item.click_input()
                                else:
                                    item.set_focus(); item.type_keys("{SPACE}")
                            except Exception as e:
                                L(f"sel {meth} err " + repr(e))
                            time.sleep(1.5)
                            v = issel(); L(f"sel {meth}: {v}"); vals.append(v)
                            if v: okSel = True; break
                        shot(app2, "ar-selected-7zip")
                        L("selection verified: " + str(okSel))
                        if not okSel and any(x is not None for x in vals):
                            raise RuntimeError("selection not verified; not clicking uninstall")
                        tb = [c for c in app2.descendants(control_type="ToolBar") if c.element_info.automation_id == "toolStrip"][0]
                        btns = [c for c in tb.children() if c.element_info.control_type == "Button"]
                        L("toolbar buttons: " + repr([b.window_text() for b in btns]))
                        btns[5].click_input()
                        L("clicked uninstall button")
                        time.sleep(6)
                        dump(app2, "uninst-dialog-1")
                        for page in range(16):
                            time.sleep(4)
                            shot(app2, f"uw-p{page+1}")
                            try: ImageGrab.grab().save(f"evidence/shots/fsuw-{page+1:02d}.png")
                            except Exception: pass
                            try:
                                for w in d.windows():
                                    t = w.window_text()
                                    if t.endswith("Uninstall") and "Bulk" not in t and t != "":
                                        shot(w, "vendor-uninstaller")
                                        L("vendor dialog: " + t + " buttons=" + repr([(b.window_text(), b.element_info.automation_id) for b in w.descendants(control_type="Button")]))
                                        for b in w.descendants(control_type="Button"):
                                            if b.window_text() == "Uninstall":
                                                try: b.invoke()
                                                except Exception: b.click_input()
                                                L("clicked vendor Uninstall"); break
                                        time.sleep(10)
                            except Exception as e:
                                L("vendor err " + repr(e))
                            bl = []
                            for c in app2.descendants(control_type="Button"):
                                try:
                                    if c.is_visible():
                                        bl.append((c.window_text(), c.element_info.automation_id, c.is_enabled()))
                                except Exception: pass
                            L(f"uw page {page+1} buttons: " + repr(bl[:25]))
                            L(f"uw exists7zip={os.path.exists(r'C:/Program Files/7-Zip')}")
                            pick = [b for b in bl if b[2] and b[1] in ("buttonNext", "button2", "buttonContinue", "buttonBegin", "buttonStart", "buttonFinish", "buttonClose")]
                            L("uw pick " + repr(pick))
                            if not pick:
                                pick = [b for b in bl if b[2] and any(w in b[0] for w in ("\u0627\u0633\u062a\u0645\u0631\u0627\u0631", "Continue", "Next", "\u0627\u0628\u062f\u0623", "Begin", "Start", "\u0627\u0646\u0647\u0627\u0621", "Finish", "\u0625\u0646\u0647\u0627\u0621"))]
                            if not pick:
                                time.sleep(8); continue
                            for c in app2.descendants(control_type="Button"):
                                if c.is_visible() and c.window_text() == pick[0][0] and c.element_info.automation_id == pick[0][1]:
                                    try: c.invoke()
                                    except Exception: c.click_input()
                                    break
                            time.sleep(8)
                        for k2 in range(4):
                            time.sleep(15)
                            L(f"uw wait {k2}: exists7zip={os.path.exists(r'C:/Program Files/7-Zip')}")
                            try: ImageGrab.grab().save(f"evidence/shots/fsw-{k2:02d}.png")
                            except Exception: pass
                        seen = set()
                        for k in range(24):
                            time.sleep(5)
                            ws = [w for w in d.windows() if w.window_text() not in ("Taskbar", "Program Manager") and not w.window_text().startswith("C:\\")]
                            names = [w.window_text() for w in ws]
                            try:
                                if k % 3 == 0: ImageGrab.grab().save(f"evidence/shots/fs-{k:02d}.png")
                            except Exception as e: L("fs err " + repr(e))
                            L(f"uninst {k}: windows={names!r} exists={os.path.exists(r'C:/Program Files/7-Zip')}")
                            for w in ws:
                                key = w.window_text()
                                if key not in seen and key != app2.window_text():
                                    seen.add(key); shot(w, f"uninst-{len(seen)}")
                                    try:
                                        L("buttons: " + repr([(b.window_text(), b.element_info.automation_id) for b in w.descendants(control_type="Button")][:20]))
                                    except Exception as e: L("btn err " + repr(e))
                    except Exception:
                        L("uninstall err " + traceback.format_exc())
        except Exception as e:
            L("lang err " + repr(e))
except Exception:
    L('EXC ' + traceback.format_exc())
