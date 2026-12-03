# Capture Lab — reusable pipeline for illustrated software tutorials

This repo turns any Windows freeware program into a finished set of annotated tutorial
images in Awad Al-Sudani's style, ready for the blog (almoatn.blogspot.com),
Sudan Net (almoatn.yoo7.com), Softara (softara.yoo7.com) and Zyzoom.

Worked example to copy from: BleachBit (`bleachbit-capture.ps1`,
`.github/workflows/bleachbit-capture.yml`, `bleachbit-shots/`, `finish_bleachbit.py`).

## Repo hygiene (read first)

- NEVER clone this repo. It carries committed binaries (installers, portable zips,
  extracted app folders, kit zips; repo zip ~536 MB). Fetch single files through raw URLs:
  `https://raw.githubusercontent.com/softara1/software-tutorial-lab/main/<path>`
  and list directories through
  `https://api.github.com/repos/softara1/software-tutorial-lab/contents/<path>` (anonymous works).
- Do NOT commit installers, portable zips, extracted app folders or review zips again.
  Runner-side downloads stay on the runner; only screenshots and scripts belong here.

## Pipeline

### 1. Capture on a GitHub Actions Windows runner

Two files per program, named after it (`<app>-capture.ps1` + `.github/workflows/<app>-capture.yml`):

- Copy `capture-template.ps1` to `<app>-capture.ps1` and fill the TODO sections:
  download from the OFFICIAL vendor URL (log SHA256), silent-install or extract portable,
  launch, then one `Shot('aN-name')` per step.
- Copy `.github/workflows/bleachbit-capture.yml`, rename, change the trigger path filter
  and the `git add <app>-shots` line. Push both files; the workflow runs on
  `windows-latest` and commits the screenshots into `<app>-shots/`.
- Runner facts: screen is 1024x768, Windows Server in Test Mode (watermark bottom-right
  of every full-screen shot — keep target windows away from the bottom-right corner,
  or plan to crop/patch it in the finisher). Popups (OneDrive, Edge first-run) appear;
  minimize-all and bring the target window to front before each shot.
- Verify clicks worked: take a `HashCrop` of the region before and after a click;
  identical hashes mean the click did nothing. Never ship a step whose hash did not change.
- Poll the run anonymously:
  `https://api.github.com/repos/softara1/software-tutorial-lab/actions/workflows/<app>-capture.yml/runs?per_page=1`

### 2. Fetch the raw shots

Download `<app>-shots/*.png` through raw URLs (see above). Check each one visually:
the window must be fully inside the frame, uncropped, with the intended state visible.

### 3. Annotate with the finisher (Awad style)

`finish_bleachbit.py` is the worked example. It uses the tutorial kit
(`3-make_tutorial.py` / kit assets, Cairo font) and produces one canvas per step:

- Gradient canvas (light blue top to deeper blue bottom), the real window screenshot
  framed with a shadow, caption band at the bottom.
- Numbered badge for the step on the TOP-LEFT corner of the framed shot.
- Red rounded boxes + pointing hand marking the exact target of the step.
- Blue Arabic labels in Cairo font, placed only in measured-empty areas of the window —
  never over buttons, icons or UI text, never close to them.
- Transparent seal (Awad's stamp) OVER areas that contain text, UNDER the explanation
  marks. Never on empty space.
- Captions only in the bottom band. The program window itself stays untouched and uncropped.
- The Windows "Test Mode" watermark must never appear in a final: crop it out; if the crop
  would slice the window, paint the corner with adjacent clean desktop texture and blend
  the seam (see `load_shot` in finish_bleachbit.py).
- Before finalizing, render-check every image and confirm every anchor: box on the exact
  target, label not covering the target or overlapping arrows.

### 4. QA-GATE (mandatory)

Nothing reaches the blog or forums before the reviewer passes it. Send the finals to the
main agent tagged QA-GATE with a full-size visual description in words; on a complaint,
reply with before/after crops of the exact point and sweep ALL images for that defect class.

### 5. Hosting

- Blog (Blogger): upload the finals to Blogger itself. Blog images live on Blogger only.
- Forums (Sudan Net, Softara, Zyzoom): upload to servimg through the Sudan Net editor's
  "رفع الصور" widget (account awadalsudani@hotmail.com). The widget rejects batches
  above 3 images and its retry buttons stay disabled after a failure — cancel failed
  entries, close the widget, reopen it fresh, upload ONE image at a time. Verify each
  uploaded URL serves the exact original bytes (curl content-length match) and dimensions.

### 6. Publish the bodies (forums)

- Forums are BBCode only. Sudan Net template is locked (topics t650/t674): snt-bb-guide
  wrapper, [h2] navy bars, [list=1] cards, centered linked images, snt-bbc-ok + snt-bbc +
  snt-bbc-copy boxes, SEO fields. Zyzoom body: basmala + banner + intro bullets + numbered
  steps + download section + closing image + signature «شرح وإعداد: عوض السوداني».
- Backup the current body before every edit (save the raw BBCode).
- Sudan Net custom theme: fill the VISIBLE editor textarea; the hidden
  `textarea[name=message]` syncs from it only when you click إرسال. Reopen the edit page
  after saving and compare.
- Same 5 (or N) QA-PASSed images on every site — identical files, identical order.
- After publishing, verify as a GUEST (no cookies): desktop and 390px mobile screenshots.
  Sudan Net lazy-loads post images on scroll — scroll before counting them.
- Credit line on real-capture tutorials: "جميع الصور في هذا الشرح لقطات حقيقية من البرنامج
  أثناء العمل على ويندوز (الإصدار X)، التقطناها خصيصاً لهذا الشرح. اضغط الصورة لتكبيرها."

### 7. Per-site browser reports

After each browser session, record how each site went
(`tools cloud_browser report --outcome`) before releasing the lease.
