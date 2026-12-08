# unigetui-capture.ps1 - capture UniGetUI 2026.3.6 main window for cover refresh on a GH Actions runner.
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
}
"@
$out="$PWD\unigetui-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Dismiss-Popups;Start-Sleep 1;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function WinByTitle($pat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $pat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function Dismiss-Popups{
  foreach($p in (Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -match 'System Properties|Program Compatibility|Performance Options|Another installer'})){
    Log "dismissing popup: $($p.MainWindowTitle)"
    try{Front $p.MainWindowHandle;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 1}catch{}
    try{$p.CloseMainWindow()|Out-Null}catch{}
    Start-Sleep 1
  }
}

# --- 1. resolve latest release from GitHub and download the official installer ---
$rel=Invoke-RestMethod 'https://api.github.com/repos/marticliment/UniGetUI/releases/latest' -Headers @{'User-Agent'='cap'} -TimeoutSec 60
$tag=$rel.tag_name;Log "latest tag=$tag"
$asset=$rel.assets | Where-Object {$_.name -eq 'UniGetUI.Installer.exe'} | Select-Object -First 1
if(!$asset){Log 'FATAL installer asset not found';exit 1}
$exe="$PWD\UniGetUI.Installer.exe"
Invoke-WebRequest $asset.browser_download_url -OutFile $exe -UseBasicParsing -TimeoutSec 900
$fv=(Get-Item $exe).VersionInfo.ProductVersion;Log "installer product version=$fv"

# --- 2. silent install (async; wait for exe AND natural installer exit, never kill) ---
$ip=Start-Process $exe -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -PassThru
$cands=@("$env:LOCALAPPDATA\Programs\UniGetUI\UniGetUI.exe","$env:ProgramFiles\UniGetUI\UniGetUI.exe")
$app=$null;$t=0
while($t -lt 600){
  foreach($c in $cands){if(Test-Path $c){$app=$c;break}}
  if($app -and $ip.HasExited){break}
  Dismiss-Popups;Start-Sleep 3;$t+=3
}
if(!$app){Log 'FATAL UniGetUI.exe not found after install (600s)';exit 1}
if(!$ip.HasExited){Log "WARN installer still running after ${t}s, proceeding"}
$av=(Get-Item $app).VersionInfo.ProductVersion;Log "installed UniGetUI.exe version=$av at $app"

# --- 3. launch (reuse the process if the installer already started it) ---
$sh.MinimizeAll();Start-Sleep 2;Dismiss-Popups
if(!(Get-Process -Name UniGetUI -ErrorAction SilentlyContinue)){Start-Process $app}
$wh=[IntPtr]::Zero;$t=0
while($t -lt 150){Dismiss-Popups;$wh=WinByTitle '*UniGetUI*';if($wh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no UniGetUI window';exit 1}
Start-Sleep 10;Dismiss-Popups;Front $wh
Mouse;Shot 'u1-first-window';Log 'u1-first-window'

# --- 4. dismiss dialogs, let packages load, capture clean main window ---
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
ClickAt 933 564;Start-Sleep 2
Dismiss-Popups;Front $wh;Start-Sleep 60
ClickAt 687 426;Start-Sleep 2
ClickAt 640 417;Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('password manager');Start-Sleep 3
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 30
Dismiss-Popups;Front $wh;Start-Sleep 2
Mouse;Shot 'u2-main';Log 'u2-main'
ClickAt 82 168;Start-Sleep 25
Dismiss-Popups;Front $wh;Start-Sleep 2
Mouse;Shot 'u3-clean';Log 'u3-clean'

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
