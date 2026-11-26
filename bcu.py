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
            sb = [c for c in app.descendants(control_type="Button") if c.window_text() == "Settings"][0]
            sb.click_input()
            time.sleep(4)
            for w in d.windows():
                L("after settings: " + w.window_text())
            sw = find(["Settings", "Properties", "Options"])
            if sw:
                shot(sw, "settings")
                dump(sw, "settings")
        except Exception as e:
            L("settings err " + repr(e))
except Exception:
    L('EXC ' + traceback.format_exc())
