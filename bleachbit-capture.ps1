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
 [DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(System.IntPtr h, int attr, out RECT r, int size);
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
function RectOf($h){$r=New-Object U32+RECT;$hr=[U32]::DwmGetWindowAttribute($h,9,[ref]$r,[Runtime.InteropServices.Marshal]::SizeOf([type][U32+RECT]));if($hr -eq 0 -and $r.Right -gt $r.Left){return $r};$r2=New-Object U32+RECT;$ok=[U32]::GetWindowRect($h,[ref]$r2);if($ok -and $r2.Right -gt $r2.Left){return $r2};return $null}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}

function Dismiss-DeepScanModal {
  # find the red 'Enable anyway' button of the Deep scan confirmation modal by color and click its center
  $b=New-Object Drawing.Bitmap 1024,768
  $g=[Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0,0,0,0,(New-Object Drawing.Size(1024,768)))
  $sx=0;$sy=0;$n=0
  for($yy=340;$yy -lt 520;$yy+=4){for($xx=150;$xx -lt 1000;$xx+=4){$p=$b.GetPixel($xx,$yy);if($p.R -gt 170 -and $p.G -lt 100 -and $p.B -lt 100){$sx+=$xx;$sy+=$yy;$n++}}}
  $g.Dispose();$b.Dispose()
  if($n -gt 20){
    $cx=[int]($sx/$n);$cy=[int]($sy/$n)
    Log "deep-scan modal red button at $cx,$cy (n=$n)"
    ClickAt $cx $cy;Start-Sleep 2
    return $true
  }
  return $false
}
function IsTicked($x,$y){
  $b=New-Object Drawing.Bitmap 16,16
  $g=[Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen($x-8,$y-7,0,0,(New-Object Drawing.Size(16,16)))
  $n=0
  for($yy=0;$yy -lt 16;$yy++){for($xx=0;$xx -lt 16;$xx++){$p=$b.GetPixel($xx,$yy);if($p.B -gt 150 -and $p.R -lt 130 -and $p.G -gt 60){$n++}}}
  $g.Dispose();$b.Dispose()
  return $n
}

# --- get BleachBit: portable zip first (no installer/UAC issues), installer fallback ---
$bbinst=$null
$zip="$PWD\BleachBit-6.0.6-portable.zip"
if(!(Test-Path $zip)){try{Invoke-WebRequest 'https://download.bleachbit.org/BleachBit-6.0.6-portable.zip' -OutFile $zip -UseBasicParsing -UserAgent 'Mozilla/5.0' -MaximumRedirection 5 -TimeoutSec 300;Log 'zip download done'}catch{Log "zip dl fail $($_.Exception.Message)"}}
if(Test-Path $zip){
  $zh=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower();Log "zip sha256=$zh"
  $dst="$PWD\bb-portable"
  Remove-Item $dst -Recurse -Force -ErrorAction SilentlyContinue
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
# enable expert mode so protected (deep scan) options are tickable without the warning banner
$ini=Join-Path (Split-Path $bbinst) 'BleachBit.ini'
Set-Content $ini "[bleachbit]`nexpert_mode = True" -Encoding ASCII
Log "ini written: $ini"
Get-Content $ini | ForEach-Object {Log "ini> $_"}

# --- seed real Thumbs.db files so Deep scan preview has real results ---
$buf=New-Object byte[] 102400;(New-Object Random).NextBytes($buf)
foreach($d in @("$env:USERPROFILE\bbjunk-a","$env:USERPROFILE\Documents\bbjunk-b","$env:USERPROFILE\Downloads\bbjunk-c")){for($i=0;$i -lt 27;$i++){$sd=New-Item -ItemType Directory -Force "$d\sub$i";[IO.File]::WriteAllBytes("$sd\Thumbs.db",$buf)}}
Log 'thumbs seeded'

# --- launch app; all clicks computed from the live window rect (GTK re-centers itself) ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $bbinst
$A=$false;$bh=[IntPtr]::Zero;$t=0
while($t -lt 180){$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$bh=$p.MainWindowHandle;$A=$true;break};Start-Sleep 3;$t+=3}
Log "bbwin $A t=$t"
if(!$A){Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"};exit 1}
Start-Sleep 10
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Front $bh
$r=RectOf $bh;Log "rect L=$($r.Left) T=$($r.Top) R=$($r.Right) B=$($r.Bottom)"
function P($dx,$dy){$rr=RectOf $script:bh;if(!$rr){Log 'FATAL no window rect';exit 1};return @([int]($rr.Left+25+$dx),[int]($rr.Top+21+$dy))}

# dismiss first-run hint by clicking empty right pane
$c=P 514 347;ClickAt $c[0] $c[1]
# accept the 'new/changed cleaner files' security warning (OK button) if shown; harmless otherwise
$c=P 564 574;ClickAt $c[0] $c[1]
Log 'security warning OK clicked'
Mouse;Shot 'a0-main';Log 'a0-main'

# --- a1: select 'Thumbs.db' under 'Deep scan' (not protected), then tick it ---
$c=P 70 199;ClickAt $c[0] $c[1]
Start-Sleep 1
$c=P 232 199
$cbx=$c[0];$cby=$c[1]
ClickAt $cbx $cby
Start-Sleep 2
$null=Dismiss-DeepScanModal
$tb=IsTicked $cbx $cby
Log "tick blue=$tb"
if($tb -lt 60){Log 'tick retry';ClickAt $cbx $cby;Start-Sleep 2;$null=Dismiss-DeepScanModal;$tb=IsTicked $cbx $cby;Log "tick2 blue=$tb"}
Mouse;Shot 'a1-checked';Log 'a1-checked'

# --- a2: Preview ---
$c=P 259 42;$rpx=$c[0];$rpy=$c[1]
$rp0=HashCrop $rpx $rpy 500 560
$c=P 44 23;ClickAt $c[0] $c[1]
Log 'preview clicked'
Start-Sleep 4
$null=Dismiss-DeepScanModal
Start-Sleep 2
$null=Dismiss-DeepScanModal
$prev='';$done=$false;$t=0
while($t -lt 420){
  Start-Sleep 8;$t+=8
  $h=HashCrop $rpx $rpy 500 560
  if($h -ne $rp0 -and $h -eq $prev){$done=$true;break}
  $prev=$h
}
Log "preview done=$done t=$t"
Start-Sleep 2
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Front $bh
Mouse;Shot 'a2-preview';Log 'a2-preview'

# --- a3: app menu (hamburger) ---
$null=Dismiss-DeepScanModal
$c=P 649 24
$m0=HashCrop ($c[0]-60) ($c[1]+15) 300 300
ClickAt $c[0] $c[1]
$m1=HashCrop ($c[0]-60) ($c[1]+15) 300 300
if($m1 -eq $m0){Log 'menu retry';ClickAt $c[0] $c[1];Start-Sleep 1;$m1=HashCrop ($c[0]-60) ($c[1]+15) 300 300}
Log "menu opened=$($m1 -ne $m0)"
Mouse;Shot 'a3-menu';Log 'a3-menu'

# --- a4: Preferences (menu item 7, direct click) ---
$c=P 650 249;ClickAt $c[0] $c[1]
Start-Sleep 3
Start-Sleep 4
Mouse;Shot 'a4-prefs';Log 'a4-prefs'
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
