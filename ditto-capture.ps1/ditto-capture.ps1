$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern System.IntPtr GetForegroundWindow();
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool EnumWindows(EnumProc cb, System.IntPtr l);
 [DllImport("user32.dll")]public static extern int GetWindowText(System.IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")]public static extern bool IsWindowVisible(System.IntPtr h);
 public delegate bool EnumProc(System.IntPtr h, System.IntPtr l);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
 public static System.IntPtr FindByTitle(string pat){
   System.IntPtr found=System.IntPtr.Zero;
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h))return true; var sb=new System.Text.StringBuilder(512); GetWindowText(h,sb,512); var t=sb.ToString(); if(t.Length>0 && System.Text.RegularExpressions.Regex.IsMatch(t,pat,System.Text.RegularExpressions.RegexOptions.IgnoreCase)){found=h;return false;} return true;},System.IntPtr.Zero);
   return found;
 }
}
"@
$out="$PWD\ditto-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
try{Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name HideIcons -Value 1 -ErrorAction Stop;Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue;Start-Sleep 3;Start-Process explorer.exe;Start-Sleep 4;Add-Content "$out\log.txt" 'desktop icons hidden'}catch{Add-Content "$out\log.txt" "hideicons fail $($_.Exception.Message)"}
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function ShotWin($h,$n){Start-Sleep 2;$r=RectOf $h;$w=$r.Right-$r.Left;$hh=$r.Bottom-$r.Top;if($w -gt 4 -and $hh -gt 4){$bmp=New-Object Drawing.Bitmap $w,$hh;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($r.Left,$r.Top,0,0,(New-Object Drawing.Size($w,$hh)));$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}}
function ShotCrop($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,($b.Height-45);$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$bmp.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function RightClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(8,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(16,0,0,0,0);Start-Sleep 2}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function ProcWin($titlePat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $titlePat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function RectOf($h){$r=New-Object U32+RECT;$null=[U32]::GetWindowRect($h,[ref]$r);return $r}
function FindWin($pat){return [U32]::FindByTitle($pat)}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function ListWins($tag){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "$tag $($_.ProcessName) :: $($_.MainWindowTitle)"}}

$exe="$PWD\DittoSetup_3_25_113_0.exe"
if(!(Test-Path $exe)){try{Invoke-WebRequest 'https://github.com/sabrogden/Ditto/releases/download/3.25.113.0/DittoSetup_3_25_113_0.exe' -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 300;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)"}}
if(!(Test-Path $exe)){Log 'FATAL no installer';exit 1}
$h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "sha256=$h"
Log "size=$((Get-Item $exe).Length)"
$sh.MinimizeAll();Start-Sleep 2
$Wt='*Setup*Ditto*'
Start-Process $exe
$t=0;$lh=[IntPtr]::Zero
while($t -lt 90){$lh=FindWin 'Select Setup Language';if($lh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "lang handle=$lh t=$t"
if($lh -ne [IntPtr]::Zero){
  Front $lh;Mouse;ShotWin $lh 'p0-language';Log 'p0-language window-only'
  [System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 4;Log 'lang ENTER sent'
}
$t=0;$hw=[IntPtr]::Zero
while($t -lt 120){$hw=ProcWin $Wt;if($hw -eq [IntPtr]::Zero){$hw=ProcWin '*Ditto*Setup*'};if($hw -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
Log "wizard handle=$hw t=$t"
ListWins 'winW:'
$names=@('p1','p2','p3','p4','p5','p6','p7','p8')
$deadline=(Get-Date).AddMinutes(10);$n=0
while((Get-Date) -lt $deadline -and $n -lt 8){
  $hw=ProcWin $Wt
  if($hw -eq [IntPtr]::Zero){$hw=ProcWin '*Ditto*Setup*'}
  if($hw -eq [IntPtr]::Zero){Log "wizard gone n=$n";break}
  Front $hw
  $r=RectOf $hw
  Mouse;Shot $names[$n];Log "shot $($names[$n]) rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
  $dexeA="$env:ProgramFiles\Ditto\Ditto.exe";$dexeB="${env:ProgramFiles(x86)}\Ditto\Ditto.exe"
  if((Test-Path $dexeA) -or (Test-Path $dexeB)){Log 'installed marker present';Front $hw;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 6;if((ProcWin $Wt) -eq [IntPtr]::Zero){Log 'finish closed';break}}
  $hx=[int]($r.Left+60);$hy=[int]($r.Top+50)
  $c0=HashCrop $hx $hy 300 200
  $adv=$false
  Front $hw;[System.Windows.Forms.SendKeys]::SendWait('%n');Start-Sleep 4
  if((ProcWin $Wt) -eq [IntPtr]::Zero){$adv=$true}else{$c1=HashCrop $hx $hy 300 200;if($c1 -ne $c0){$adv=$true}}
  Log "alt-n adv=$adv"
  if(!$adv){
    Front $hw;[System.Windows.Forms.SendKeys]::SendWait('%a');Start-Sleep 1
    [System.Windows.Forms.SendKeys]::SendWait('%n');Start-Sleep 4
    $c1=HashCrop $hx $hy 300 200
    if((ProcWin $Wt) -eq [IntPtr]::Zero -or $c1 -ne $c0){$adv=$true}
    Log "alt-a+n adv=$adv"
  }
  if(!$adv){
    Front $hw;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 4
    $c1=HashCrop $hx $hy 300 200
    if((ProcWin $Wt) -eq [IntPtr]::Zero -or $c1 -ne $c0){$adv=$true}
    Log "enter adv=$adv"
  }
  if(!$adv){Front $hw;ClickAt ([int]($r.Right-190)) ([int]($r.Bottom-35));Start-Sleep 4;$c1=HashCrop $hx $hy 300 200;if((ProcWin $Wt) -eq [IntPtr]::Zero -or $c1 -ne $c0){$adv=$true};Log "coord adv=$adv"}
  if(!$adv){Log "STUCK n=$n";ListWins 'stuck:';break}
  $n++
}
Log "install loop done n=$n"
ListWins 'win2:'
# ensure Ditto running
$dexe="$env:ProgramFiles\Ditto\Ditto.exe"
if(!(Test-Path $dexe)){$dexe="${env:ProgramFiles(x86)}\Ditto\Ditto.exe"}
Log "ditto exe=$dexe exists=$(Test-Path $dexe)"
$dp=Get-Process Ditto -ErrorAction SilentlyContinue | Select-Object -First 1
if(!$dp -and (Test-Path $dexe)){Start-Process $dexe;Log 'ditto launched'}
$t=0;while($t -lt 60){$dp=Get-Process Ditto -ErrorAction SilentlyContinue | Select-Object -First 1;if($dp){break};Start-Sleep 3;$t+=3}
Log "ditto proc=$($dp -ne $null) t=$t"
Start-Sleep 5
# close stray dialogs (System Properties / Performance Options paging-file notice); ENTER opens Performance Options, so use Alt+F4
for($i=0;$i -lt 4;$i++){
  $closed=0
  foreach($pat in @('Performance Options','System Properties','paging file')){
    $dh=FindWin $pat
    if($dh -ne [IntPtr]::Zero){Front $dh;[System.Windows.Forms.SendKeys]::SendWait('%{F4}');Start-Sleep 2;$closed=1;Log "closed $pat"}
  }
  if($closed -eq 0){break}
}
# a1: tray icon near clock
$sh.MinimizeAll();Start-Sleep 2
Mouse;Shot 'a1-tray';Log 'a1-tray'
ClickAt 812 745;Start-Sleep 3;Mouse;Shot 'a1b-tray-open';Log 'a1b-tray-open'
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
# seed clipboard entries (ASCII to avoid menu mojibake)
Set-Clipboard 'First item - shopping list 111';Start-Sleep 2
Set-Clipboard 'Second item - https://sourceforge.net 222';Start-Sleep 2
Set-Clipboard 'Third item - call Sam at 5pm 333';Start-Sleep 2
Log 'clipboard seeded'
# open notepad as paste target
Start-Process notepad
$t=0;while($t -lt 30){$nh=ProcWin '*Notepad*';if($nh -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
Front $nh;Log "notepad=$nh"
# a2: open Ditto menu with Ctrl+`
[System.Windows.Forms.SendKeys]::SendWait('^`')
$t=0;while($t -lt 30){$dw=FindWin '^Ditto';if($dw -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
Log "ditto menu=$dw t=$t"
ListWins 'win3:'
Start-Sleep 2;Mouse;ShotCrop 'a2-menu';Log 'a2-menu cropped'
# a3: search inside menu
[System.Windows.Forms.SendKeys]::SendWait('Third');Start-Sleep 3;Mouse;ShotCrop 'a3-search';Log 'a3-search cropped'
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
# a4: context menu (paste as plain text)
[System.Windows.Forms.SendKeys]::SendWait('^`');Start-Sleep 3
[System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep 1
RightClickAt 170 110;Start-Sleep 3;Mouse;ShotCrop 'a4-context';Log 'a4-context cropped'
# hover Special Paste row to open its submenu (plain-text paste route)
[U32]::SetCursorPos(280,190);Start-Sleep 3;ShotCrop 'a4b-submenu';Log 'a4b-submenu cropped'
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
# a5: paste an item into notepad
Front $nh
[System.Windows.Forms.SendKeys]::SendWait('^`');Start-Sleep 3
[System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 4
Front $nh;Mouse;ShotCrop 'a5-pasted';Log 'a5-pasted cropped'
ListWins 'win4:'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
