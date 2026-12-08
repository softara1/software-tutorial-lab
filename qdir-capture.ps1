# qdir-capture.ps1 - capture Q-Dir 12.87 download/install/first-run steps on a GH Actions runner.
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
$out="$PWD\qdir-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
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

# --- 1. download the official installer zip from softwareok.com ---
$zip="$PWD\Q-Dir_Installer_x64.zip"
Invoke-WebRequest 'https://www.softwareok.com/Download/Q-Dir_Installer_x64.zip' -OutFile $zip -UseBasicParsing -TimeoutSec 300
Expand-Archive -Path $zip -DestinationPath "$PWD\qdir" -Force
$exe=Get-ChildItem "$PWD\qdir" -Recurse -Filter '*Installer*x64*.exe' | Select-Object -First 1
if(!$exe){$exe=Get-ChildItem "$PWD\qdir" -Recurse -Filter '*.exe' | Select-Object -First 1}
if(!$exe){Log 'FATAL installer exe not found in zip';exit 1}
$fv=$exe.VersionInfo.ProductVersion;Log "installer=$($exe.FullName) version=$fv"

# --- 2. official download page in Edge (real browser shot) ---
$sh.MinimizeAll();Start-Sleep 2
$edge=@("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe","$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object {Test-Path $_} | Select-Object -First 1
if(!$edge){$edge='msedge.exe'}
Start-Process $edge -ArgumentList '--no-first-run','--no-default-browser-check','--start-maximized','https://www.softwareok.com/?seite=Freeware/Q-Dir'
Start-Sleep 15;Dismiss-Popups
$eh=WinByTitle '*Q-Dir*';if($eh -eq [IntPtr]::Zero){$eh=WinByTitle '*Edge*'}
if($eh -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($eh,3);Front $eh}
ClickAt 733 653;Start-Sleep 2
Mouse;Shot 'q01-download-page';Log 'q01-download-page'
Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue;Start-Sleep 3

# --- 3. Explorer showing the downloaded installer file ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process explorer.exe -ArgumentList "/select,`"$($exe.FullName)`""
Start-Sleep 6;Dismiss-Popups
$xh=WinByTitle '*qdir*';if($xh -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($xh,3);Front $xh}
Mouse;Shot 'q02-installer-file';Log 'q02-installer-file'

# --- 4. run the installer: single Quick Install page, click Install ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $exe.FullName
$wh=[IntPtr]::Zero;$t=0
while($t -lt 120){Dismiss-Popups;$wh=WinByTitle '*Quick Install*';if($wh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no setup window';$tt=Get-Process -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowTitle}|ForEach-Object{$_.MainWindowTitle};Log ('titles: '+($tt -join ' | '));exit 1}
Front $wh;Start-Sleep 3
Mouse;Shot 'q03-quick-install';Log 'q03-quick-install'
ClickAt 714 522;Start-Sleep 3
Mouse;Shot 'q04-after-install-click';Log 'q04-after-install-click'

# --- 5. first-run License-Agreement: accept, then main window ---
$lh=[IntPtr]::Zero;$t=0
while($t -lt 120){Dismiss-Popups;$lh=WinByTitle '*License*';if($lh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($lh -ne [IntPtr]::Zero){
  Front $lh;Start-Sleep 3
  Mouse;Shot 'q05-license';Log 'q05-license'
  ClickAt 241 474;Start-Sleep 2
  Mouse;Shot 'q06-license-accepted';Log 'q06-license-accepted'
  ClickAt 810 467;Start-Sleep 5
  Mouse;Shot 'q07-after-license-ok';Log 'q07-after-license-ok'
}else{Log 'WARN no license window appeared'}
$qh=[IntPtr]::Zero;$t=0
while($t -lt 90){Dismiss-Popups;$qh=WinByTitle '*Q-Dir*';if($qh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($qh -eq [IntPtr]::Zero){Log 'FATAL no Q-Dir main window';$tt=Get-Process -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowTitle}|ForEach-Object{$_.MainWindowTitle};Log ('titles: '+($tt -join ' | '))}else{
  $null=[U32]::ShowWindow($qh,3);Front $qh;Start-Sleep 5
  Mouse;Shot 'q08-main-window';Log 'q08-main-window'
  Start-Sleep 10;Dismiss-Popups;Front $qh
  Mouse;Shot 'q09-main-settled';Log 'q09-main-settled'
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
