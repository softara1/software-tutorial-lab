# virtualbox-capture.ps1 v2 - capture VirtualBox install + manager + New-VM wizard on a GH Actions runner.
# v2 fixes: dismiss paging-file/Program-Compatibility popups before shots, retry installer rect,
# maximize manager, correct New-button coords, robust New-VM wizard page advance.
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
 [DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(System.IntPtr h, int attr, out RECT r, int size);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
}
"@
$out="$PWD\virtualbox-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Dismiss-Popups;Start-Sleep 1;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function RectOf($h){$r=New-Object U32+RECT;$hr=[U32]::DwmGetWindowAttribute($h,9,[ref]$r,[Runtime.InteropServices.Marshal]::SizeOf([type][U32+RECT]));if($hr -eq 0 -and $r.Right -gt $r.Left){return $r};$r2=New-Object U32+RECT;$ok=[U32]::GetWindowRect($h,[ref]$r2);if($ok -and $r2.Right -gt $r2.Left){return $r2};return $null}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function WinByTitle($pat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $pat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function Dismiss-Popups{
  foreach($p in (Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -match 'System Properties|Program Compatibility|Performance Options|Another installer'})){
    Log "dismissing popup: $($p.MainWindowTitle)"
    try{Front $p.MainWindowHandle;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 1;ClickAt 670 481}catch{}
    try{$p.CloseMainWindow()|Out-Null}catch{}
    Start-Sleep 1
  }
}

# --- 1. resolve latest version + download the official Windows installer ---
$v=(Invoke-WebRequest 'https://download.virtualbox.org/virtualbox/LATEST-STABLE.TXT' -UseBasicParsing -TimeoutSec 60).Content.Trim()
Log "latest stable=$v"
$idx=(Invoke-WebRequest "https://download.virtualbox.org/virtualbox/$v/" -UseBasicParsing -TimeoutSec 60).Content
$m=[regex]::Match($idx,'VirtualBox-[0-9.]+-[0-9]+-Win\.exe')
if(!$m.Success){Log 'FATAL no Win exe link';exit 1}
$fn=$m.Value;Log "file=$fn"
$exe="$PWD\$fn"
Invoke-WebRequest "https://download.virtualbox.org/virtualbox/$v/$fn" -OutFile $exe -UseBasicParsing -TimeoutSec 600
$hash=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "sha256=$hash"
$sum=(Invoke-WebRequest "https://download.virtualbox.org/virtualbox/$v/SHA256SUMS" -UseBasicParsing -TimeoutSec 60).Content
if($sum -match $hash){Log 'sha256 matches official SHA256SUMS'}else{Log 'WARN sha256 not found in SHA256SUMS'}

# --- 2. pre-trust Oracle's signing cert so driver prompts never appear ---
$sig=Get-AuthenticodeSignature $exe
if($sig.SignerCertificate){
  $cer="$PWD\oracle-vbox.cer"
  Export-Certificate -Cert $sig.SignerCertificate -FilePath $cer -Force | Out-Null
  certutil -addstore -f TrustedPublisher $cer | Out-Null
  certutil -addstore -f Root $cer | Out-Null
  Log "cert trusted: $($sig.SignerCertificate.Subject)"
}

# --- 3. installer wizard shots (no install clicks; silent install below) ---
$proc=Start-Process $exe -PassThru
$wh=[IntPtr]::Zero;$t=0
while($t -lt 120){
  $wh=WinByTitle '*Oracle VirtualBox*Installer*'
  if($wh -ne [IntPtr]::Zero){break}
  Start-Sleep 2;$t+=2
}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no installer window';exit 1}
Start-Sleep 8
# wizard is centered on 1024x768: Next ~ (615,525). Dismiss paging-file popup by its OK button (670,481) if present
Dismiss-Popups
Front $wh
ClickAt 670 481;Start-Sleep 2   # OK on paging-file popup (empty text area otherwise)
ClickAt 351 551;Start-Sleep 1   # Cancel on Performance Options window if it opened (wizard border otherwise)
Front $wh;Start-Sleep 1
Mouse;Shot 'p1-welcome';Log 'p1-welcome'
$nx=615;$ny=525
ClickAt $nx $ny;Start-Sleep 2
Mouse;Shot 'p2-license';Log 'p2-license'
ClickAt 313 450;Start-Sleep 1   # I accept the terms
Mouse;Shot 'p3-license-accepted';Log 'p3-license-accepted'
ClickAt $nx $ny;Start-Sleep 2
Mouse;Shot 'p4-custom';Log 'p4-custom'
ClickAt $nx $ny;Start-Sleep 2
Mouse;Shot 'p5-options';Log 'p5-options'
# leave the wizard without installing
Get-Process | Where-Object {$_.MainWindowTitle -like '*Oracle VirtualBox*Installer*'} | ForEach-Object {Log "closing wizard $($_.Id)";$_.CloseMainWindow()|Out-Null}
Start-Sleep 3
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Dismiss-Popups
Stop-Process -Name msiexec -Force -ErrorAction SilentlyContinue
Get-Process | Where-Object {$_.Name -like 'VirtualBox-*'} | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 10
$p=Start-Process $exe -ArgumentList '--silent','--msiparams','REBOOT=ReallySuppress' -PassThru
$vb="$env:ProgramFiles\Oracle\VirtualBox\VirtualBox.exe";$t=0
while(!(Test-Path $vb) -and $t -lt 300){Dismiss-Popups;Start-Sleep 5;$t+=5}
Get-Process | Where-Object {$_.Name -like 'VirtualBox-*'} | Stop-Process -Force -ErrorAction SilentlyContinue
$t2=0;while((Get-Process msiexec,VirtualBox-* -ErrorAction SilentlyContinue) -and $t2 -lt 90){Start-Sleep 3;$t2+=3}
Start-Sleep 10
$vb="$env:ProgramFiles\Oracle\VirtualBox\VirtualBox.exe"
if(!(Test-Path $vb)){Log 'FATAL VirtualBox.exe not found after install';exit 1}
Log 'installed'

# --- 5. Manager main window (maximized) ---
$sh.MinimizeAll();Start-Sleep 2
Dismiss-Popups
Start-Process $vb
$mwh=[IntPtr]::Zero;$t=0
while($t -lt 120){Dismiss-Popups;$mwh=WinByTitle '*VirtualBox Manager*';if($mwh -eq [IntPtr]::Zero){$mwh=WinByTitle '*VirtualBox*'};if($mwh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($mwh -eq [IntPtr]::Zero){Log 'FATAL manager window not found';exit 1}
Start-Sleep 6
Dismiss-Popups
Start-Sleep 2;Front $mwh
ClickAt 628 463;Start-Sleep 1   # OK on any stray installer error box
Front $mwh
Mouse;Shot 'a0-manager';Log 'a0-manager'

# --- 6. New VM wizard ---
$c=@(322,95);$h0=HashCrop 200 200 600 400
ClickAt $c[0] $c[1];Start-Sleep 3
$h1=HashCrop 200 200 600 400
if($h1 -eq $h0){Log 'new retry';ClickAt $c[0] $c[1];Start-Sleep 3}
$dwh=[IntPtr]::Zero;$t=0
while($t -lt 30){$dwh=WinByTitle '*New Virtual Machine*';if($dwh -ne [IntPtr]::Zero){break};Start-Sleep 2;$t+=2}
Log "dialog found=$($dwh -ne [IntPtr]::Zero)"
Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"}
if($true){
  Start-Sleep 1;ClickAt 600 277
  Mouse;Shot 'a1-newvm-name';Log 'a1-newvm-name'
  [System.Windows.Forms.SendKeys]::SendWait('Windows 11 Lab');Start-Sleep 2
  Mouse;Shot 'a2-newvm-named';Log 'a2-newvm-named'
  ClickAt 783 542;Start-Sleep 3
  Mouse;Shot 'a3-newvm-hardware';Log 'a3-newvm-hardware'
  ClickAt 783 542;Start-Sleep 3
  Mouse;Shot 'a5-newvm-disk';Log 'a5-newvm-disk'
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
}
Front $mwh;Mouse;Shot 'a4-manager-after';Log 'a4-manager-after'

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
