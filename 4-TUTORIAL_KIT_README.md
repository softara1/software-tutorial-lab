# tutorial_kit: illustrated program tutorial generator (Awad Alsudani style)

Each new program needs only: real screenshots + a steps.json. The kit adds the round seal,
Cairo text, his stamps (hand, green arrows, hand-drawn numbers 1..11), red boxes, and writes the
matching Blogger HTML section. The 7-Zip example reproduces the approved images pixel for pixel.

## Run
    pip install pillow   # needs libraqm for Arabic (python3-pil with raqm)
    python3 make_tutorial.py examples/7zip/steps.json --out out
    # out/s01.png ... and out/section.html (images show IMAGE_URL_sNN.png placeholders)
    # after hosting the images: --urls urls.json  where urls.json = {"s01.png": "https://...", ...}

## steps.json
Top: title, intro, shots_dir (folder of screenshots next to steps.json), steps[].
Each step (order = step number, badge number = position):
- src, crop [x1,y1,x2,y2] on the raw screenshot (cut off the invisible window border), scale
- all other coordinates are in the OUTPUT image (after crop and scale)
- seal: {size, pos:[x,y] | {center:[dx,dy]}} (his original seal, assets/seal.png). Put it on empty window area
- label: {x, y, size, lines}: Cairo Black blue text, right-aligned at x. x/y can be a number, "R-30" (width-30) or "B-150" (height-150). A line is "عربي" or ["عربي","English"]
- boxes: [[x1,y1,x2,y2,width]] red rounded boxes around the exact control
- hand: {tip:[x,y], width, kind: hand_256 | hand_point | hand_point2 | hand_point3 | hand_point4}: fingertip lands on tip
- arrow: {tail, head, width, color: green|blue|red}: picks his arrow2_* by direction, head lands on head
- badge: [x,y,r]: his hand-drawn circled number, equals the step number (override with "number")
- heading (null for none), text (HTML), alt: used in section.html

## Rules (from Mansour)
Text inside the window in empty areas, never over icons/controls or button labels. Mark every
instruction with box + hand/arrow. Seal on every image. Text in Cairo. Real screenshots, no redraws.

## Capturing screenshots
Use a Windows machine or the GitHub Actions windows runner (see ../../cap.ps1 style: window-rect
captures, 7zG dialogs, classic context menu via "Show more options"). Crop the ~8px invisible border.

assets/: Cairo.ttf, seal.png (his original 0117.png), stamps/ (from his Snagit pack, Copyright Awad Alsudani).
