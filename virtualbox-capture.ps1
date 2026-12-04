# virtualbox-capture.ps1 - capture VirtualBox install + manager + New-VM wizard on a GH Actions runner.
# Based on capture-template.ps1. Official source only: download.virtualbox.org.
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
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function RectOf($h){$r=New-Object U32+RECT;$hr=[U32]::DwmGetWindowAttribute($h,9,[ref]$r,[Runtime.InteropServices.Marshal]::SizeOf([type][U32+RECT]));if($hr -eq 0 -and $r.Right -gt $r.Left){return $r};$r2=New-Object U32+RECT;$ok=[U32]::GetWindowRect($h,[ref]$r2);if($ok -and $r2.Right -gt $r2.Left){return $r2};return $null}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function WinByTitle($pat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $pat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}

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

# --- 3. installer wizard shots (before any install clicks) ---
$proc=Start-Process $exe -PassThru
$wh=[IntPtr]::Zero;$t=0
while($t -lt 120){$wh=WinByTitle '*VirtualBox*';if($wh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no installer window';Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"};exit 1}
Start-Sleep 4;Front $wh
$r=RectOf $wh;Log "installer rect L=$($r.Left) T=$($r.Top) R=$($r.Right) B=$($r.Bottom)"
function IP($dx,$dy){$rr=RectOf $script:wh;if(!$rr){Log 'no installer rect';return @(0,0)};return @([int](($rr.Left+$rr.Right)/2-250+$dx),[int](($rr.Top+$rr.Bottom)/2-180+$dy))}
Mouse;Shot 'p1-welcome';Log 'p1-welcome'
# Next -> Custom Setup (location/features)
$c=IP 210 155;$h0=HashCrop $c[0] ($c[1]-160) 400 300;ClickAt $c[0] $c[1];Start-Sleep 2
Mouse;Shot 'p2-custom';Log 'p2-custom'
# Next -> options page (shortcuts/python bindings)
ClickAt $c[0] $c[1];Start-Sleep 2;Mouse;Shot 'p3-options';Log 'p3-options'
# Cancel out without installing via GUI (silent install below keeps it deterministic)
$sh.MinimizeAll();Start-Sleep 1
Get-Process | Where-Object {$_.MainWindowTitle -like '*VirtualBox*'} | ForEach-Object {Log "closing wizard $($_.Id)";$_.CloseMainWindow()|Out-Null}
Start-Sleep 3
# confirm-cancel dialog may appear: press ESC
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Stop-Process -Name 'VirtualBox-*' -Force -ErrorAction SilentlyContinue

# --- 4. silent install ---
$p=Start-Process $exe -ArgumentList '-s','-l' -PassThru
try{Wait-Process -Id $p.Id -Timeout 600 -ErrorAction Stop}catch{Log 'install wait timeout'}
Start-Sleep 5
$vb="$env:ProgramFiles\Oracle\VirtualBox\VirtualBox.exe"
if(!(Test-Path $vb)){Log 'FATAL VirtualBox.exe not found after install';exit 1}
Log 'installed'

# --- 5. Manager main window ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $vb
$mwh=[IntPtr]::Zero;$t=0
while($t -lt 120){$mwh=WinByTitle '*VirtualBox*';if($mwh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($mwh -eq [IntPtr]::Zero){Log 'FATAL manager window not found';exit 1}
Start-Sleep 8
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
Front $mwh
$r=RectOf $mwh;Log "manager rect L=$($r.Left) T=$($r.Top) R=$($r.Right) B=$($r.Bottom)"
function MP($dx,$dy){$rr=RectOf $script:mwh;if(!$rr){Log 'FATAL no manager rect';exit 1};return @([int]($rr.Left+$dx),[int]($rr.Top+$dy))}
Mouse;Shot 'a0-manager';Log 'a0-manager'

# --- 6. New VM wizard: click the New button (toolbar, near left) ---
$c=MP 100 60;$h0=HashCrop ($c[0]) ($c[1]+80) 400 400
ClickAt $c[0] $c[1];Start-Sleep 3
$h1=HashCrop ($c[0]) ($c[1]+80) 400 400
if($h1 -eq $h0){Log 'new retry';ClickAt $c[0] $c[1];Start-Sleep 3}
$dwh=WinByTitle '*new*';if($dwh -eq [IntPtr]::Zero){$dwh=WinByTitle '*Create*'}
if($dwh -ne [IntPtr]::Zero){Front $dwh}
Mouse;Shot 'a1-newvm-name';Log 'a1-newvm-name'
# wizard pages: click Next-equivalent (button bottom-right of dialog)
if($dwh -ne [IntPtr]::Zero){
  $dr=RectOf $dwh
  $nx=[int]($dr.Right-60);$ny=[int]($dr.Bottom-45)
  $p0=HashCrop ($dr.Left+40) ($dr.Top+60) 500 300
  ClickAt $nx $ny;Start-Sleep 2
  $p1=HashCrop ($dr.Left+40) ($dr.Top+60) 500 300
  if($p1 -ne $p0){Mouse;Shot 'a2-newvm-hardware';Log 'a2-newvm-hardware'
    ClickAt $nx $ny;Start-Sleep 2;Mouse;Shot 'a3-newvm-disk';Log 'a3-newvm-disk'
  }else{Log 'next click did nothing'}
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1
}
Front $mwh;Mouse;Shot 'a4-manager-after';Log 'a4-manager-after'

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
