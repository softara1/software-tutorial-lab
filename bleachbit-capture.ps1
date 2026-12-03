$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr after, int x,int y,int cx,int cy, uint f);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
}
"@
$out="$PWD\bleachbit-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function ProcWin($titlePat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $titlePat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}

# --- get BleachBit: portable zip first (no installer/UAC issues), installer fallback ---
$bbinst=$null
$zip="$PWD\BleachBit-6.0.6-portable.zip"
if(!(Test-Path $zip)){try{Invoke-WebRequest 'https://download.bleachbit.org/BleachBit-6.0.6-portable.zip' -OutFile $zip -UseBasicParsing -UserAgent 'Mozilla/5.0' -MaximumRedirection 5 -TimeoutSec 300;Log 'zip download done'}catch{Log "zip dl fail $($_.Exception.Message)"}}
if(Test-Path $zip){
  $zh=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower();Log "zip sha256=$zh"
  $dst="$PWD\bb-portable"
  try{Expand-Archive $zip -DestinationPath $dst -Force;Log 'expand done'}catch{Log "expand fail $($_.Exception.Message)"}
  $f=Get-ChildItem $dst -Recurse -Filter bleachbit.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if($f){$bbinst=$f.FullName}
}
if(!$bbinst){
  Log 'portable failed; trying silent installer'
  $exe="$PWD\BleachBit-6.0.6-setup.exe"
  if(Test-Path $exe){
    $h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "sha256=$h"
    $p=Start-Process $exe -ArgumentList '/S' -PassThru
    try{Wait-Process -Id $p.Id -Timeout 90 -ErrorAction Stop}catch{Log 'launcher wait timeout'}
    for($i=0;$i -lt 75 -and !$bbinst;$i++){
      Start-Sleep 2
      foreach($c in @("${env:ProgramFiles(x86)}\BleachBit\bleachbit.exe","${env:ProgramFiles}\BleachBit\bleachbit.exe","$env:LOCALAPPDATA\BleachBit\bleachbit.exe")){if(Test-Path $c){$bbinst=$c;break}}
    }
  }
}
Log "bbinst=$bbinst"
if(!$bbinst){Log 'FATAL bleachbit.exe not found';exit 1}

# --- launch app, normalize window position/size ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $bbinst
$A=$false;$bh=[IntPtr]::Zero;$t=0
while($t -lt 180){$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$bh=$p.MainWindowHandle;$A=$true;break};Start-Sleep 3;$t+=3}
Log "bbwin $A t=$t"
if(!$A){Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"};exit 1}
Start-Sleep 10
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Front $bh
# window observed at (111,31) size 801x651 on the 1024x768 runner; pin it there
$null=[U32]::SetWindowPos($bh,[IntPtr]::Zero,111,31,801,651,0x0040);Start-Sleep 2
Front $bh

# dismiss first-run hint by clicking empty right pane
ClickAt 650 400
Mouse;Shot 'a0-main';Log 'a0-main'

# --- a1: select 'Temporary files' row (shows description), then tick its checkbox ---
# layout at pinned position: row 'Temporary files' label (213,256), checkbox (343,256)
$cb0=HashCrop 335 249 16 16
ClickAt 213 256
Start-Sleep 1
ClickAt 343 256
Start-Sleep 1
$cb1=HashCrop 335 249 16 16
if($cb1 -eq $cb0){Log 'tick retry';ClickAt 343 256;Start-Sleep 1;$cb1=HashCrop 335 249 16 16}
Log "tick changed=$($cb1 -ne $cb0)"
Mouse;Shot 'a1-checked';Log 'a1-checked'

# --- a2: Preview ---
$rp0=HashCrop 395 95 500 560
ClickAt 158 56
Log 'preview clicked'
$prev='';$done=$false;$t=0
while($t -lt 200){
  Start-Sleep 8;$t+=8
  $h=HashCrop 395 95 500 560
  if($h -ne $rp0 -and $h -eq $prev){$done=$true;break}
  $prev=$h
}
Log "preview done=$done t=$t"
Start-Sleep 2
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Front $bh
Mouse;Shot 'a2-preview';Log 'a2-preview'

# --- a3: app menu (hamburger at 760,55) ---
$m0=HashCrop 700 70 300 300
ClickAt 760 55
$m1=HashCrop 700 70 300 300
if($m1 -eq $m0){Log 'menu retry';ClickAt 760 55;$m1=HashCrop 700 70 300 300}
Log "menu opened=$($m1 -ne $m0)"
Mouse;Shot 'a3-menu';Log 'a3-menu'

# --- a4: Preferences (first menu item) ---
[System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3
$ph=[IntPtr]::Zero;$t=0
while($t -lt 12){$ph=ProcWin '*Preferences*';if($ph -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
Log "pref win=$ph"
if($ph -ne [IntPtr]::Zero){
  Front $ph;Start-Sleep 1
  Mouse;Shot 'a4-prefs';Log 'a4-prefs'
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
}else{
  Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win4: $($_.ProcessName) :: $($_.MainWindowTitle)"}
  Shot 'a4-prefs-failed'
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
