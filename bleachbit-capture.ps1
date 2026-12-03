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

# --- seed demo junk + custom cleaner so the preview has real results ---
$junk="$env:TEMP\bbjunk";New-Item -ItemType Directory -Force $junk|Out-Null
$buf=New-Object byte[] 262144;(New-Object Random).NextBytes($buf)
for($i=0;$i -lt 200;$i++){[IO.File]::WriteAllBytes("$junk\temp$i.tmp",$buf)}
Log 'junk seeded'
$xml=@'
<?xml version="1.0" encoding="UTF-8"?>
<cleaner id="ajunkdemo">
  <label>AJunk demo</label>
  <description>Sample junk files for demonstration</description>
  <option id="tempfiles">
    <label>Temporary files</label>
    <description>Delete the temporary files</description>
    <action command="delete" search="walk.files" path="%TEMP%\bbjunk"/>
  </option>
</cleaner>
'@
$cdirs=@("$env:APPDATA\BleachBit\cleaners","$PWD\bb-portable\BleachBit-Portable\Data\cleaners","$PWD\bb-portable\BleachBit-Portable\Data\settings\cleaners")
foreach($d in $cdirs){try{New-Item -ItemType Directory -Force $d|Out-Null;Set-Content "$d\ajunkdemo.xml" $xml -Encoding UTF8;Log "cleaner xml -> $d"}catch{Log "xml fail $d"}}

$con=Join-Path (Split-Path $bbinst) 'bleachbit_console.exe'
if(Test-Path $con){
  $ver=& $con --version 2>&1 | Out-String;Log "version: $($ver.Trim())"
  $lst=& $con --list-cleaners 2>&1 | Out-String
  Log ("cleaners count=" + (($lst -split "`n").Count) + " ajunk=" + ($lst -match 'ajunk'))
  $pv=& $con --preview ajunkdemo.tempfiles 2>&1 | Out-String
  Log "console preview head: $(($pv -split "`n" | Select-Object -First 3) -join ' | ')"
}else{Log 'no console exe'}

# --- warm launch to discover the real options dir, then re-drop cleaner XML there ---
Start-Process $bbinst
Start-Sleep 15
Get-Process bleachbit -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$inis=Get-ChildItem "$env:APPDATA\BleachBit","$env:LOCALAPPDATA\BleachBit","$PWD\bb-portable" -Recurse -Filter bleachbit.ini -ErrorAction SilentlyContinue
foreach($f in $inis){Log "ini: $($f.FullName)"}
foreach($f in $inis){$cd=Join-Path (Split-Path $f.FullName) 'cleaners';New-Item -ItemType Directory -Force $cd|Out-Null;Set-Content "$cd\ajunkdemo.xml" $xml -Encoding UTF8;Log "xml2 -> $cd"}
if(Test-Path $con){$lst2=& $con --list-cleaners 2>&1 | Out-String;Log ("recheck ajunk=" + ($lst2 -match 'ajunk'))}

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

# --- a1: select 'Temporary files' under 'AJunk demo' (first section), then tick it ---
$c=P 70 84;ClickAt $c[0] $c[1]
Start-Sleep 1
$c=P 232 84
$cb0=HashCrop ($c[0]-8) ($c[1]-7) 16 16
ClickAt $c[0] $c[1]
Start-Sleep 1
$cb1=HashCrop ($c[0]-8) ($c[1]-7) 16 16
if($cb1 -eq $cb0){Log 'tick retry';ClickAt $c[0] $c[1];Start-Sleep 1;$cb1=HashCrop ($c[0]-8) ($c[1]-7) 16 16}
Log "tick changed=$($cb1 -ne $cb0)"
Mouse;Shot 'a1-checked';Log 'a1-checked'

# --- a2: Preview ---
$c=P 259 42;$rpx=$c[0];$rpy=$c[1]
$rp0=HashCrop $rpx $rpy 500 560
$c=P 44 23;ClickAt $c[0] $c[1]
Log 'preview clicked'
$prev='';$done=$false;$t=0
while($t -lt 200){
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
