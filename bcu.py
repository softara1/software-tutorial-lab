import os, sys, time, threading, subprocess, json, hashlib, urllib.request, zipfile
from PIL import ImageGrab
from pywinauto import Desktop
os.makedirs("evidence/shots", exist_ok=True)
stop = False
n = [0]
def shots():
    while not stop:
        try:
            n[0] += 1
            ImageGrab.grab().save(f"evidence/shots/auto-{n[0]:03d}.png")
        except Exception as e:
            open("evidence/shot-errors.txt", "a").write(str(e) + "\n")
        time.sleep(2)
threading.Thread(target=shots, daemon=True).start()
url = "https://github.com/BCUninstaller/Bulk-Crap-Uninstaller/releases/download/v6.3/BCUninstaller_6.3.0_setup.exe"
exp = "d89c81f4dd029b4862fc6261262a4a9851a6948827af3e55d54e9a8c53b13d88"
urllib.request.urlretrieve(url, "setup.exe")
h = hashlib.sha256(open("setup.exe", "rb").read()).hexdigest()
open("evidence/sha256.txt", "w").write(h + " expected " + exp + " match=" + str(h == exp) + "\n")
if h != exp:
    sys.exit(1)
p = subprocess.Popen(["setup.exe"])
d = Desktop(backend="uia")
log = open("evidence/steps.txt", "w")
def dump(w, name):
    try:
        with open(f"evidence/tree-{name}.txt", "w", encoding="utf-8") as f:
            for c in w.descendants():
                f.write(f"{c.element_info.control_type}|{c.window_text()}|{c.element_info.automation_id}\n")
    except Exception as e:
        log.write("dump err " + str(e) + "\n")
def press(names, timeout=60):
    t = time.time()
    while time.time() - t < timeout:
        for w in d.windows():
            for b in w.descendants(control_type="Button"):
                tx = b.window_text().replace("&", "").strip().lower()
                if tx in names and b.is_enabled():
                    log.write(f"click {tx} in {w.window_text()}\n"); log.flush()
                    time.sleep(2.5)
                    b.click_input()
                    return True
        time.sleep(1)
    return False
time.sleep(6)
for w in d.windows():
    log.write("win: " + w.window_text() + "\n")
for i in range(12):
    if not press({"ok", "next >", "next", "install", "yes", "i accept the agreement", "finish"}, 40):
        break
    time.sleep(2)
    for w in d.windows():
        for r in w.descendants(control_type="RadioButton"):
            if "accept" in r.window_text().lower():
                r.click_input()
time.sleep(10)
exe = r"C:\Program Files\BCUninstaller\BCUninstaller.exe"
log.write("installed exe exists: " + str(os.path.exists(exe)) + "\n"); log.flush()
if os.path.exists(exe):
    subprocess.Popen([exe])
    time.sleep(40)
    for w in d.windows():
        log.write("app win: " + w.window_text() + "\n")
        if "uninstaller" in w.window_text().lower():
            dump(w, "main")
    time.sleep(15)
else:
    for w in d.windows():
        dump(w, "inst")
stop = True
time.sleep(3)
