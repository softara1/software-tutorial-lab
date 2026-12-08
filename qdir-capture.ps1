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
function Titles(){Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle} | ForEach-Object {$_.MainWindowTitle}}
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
$edge=@("$env:ProgramFiles (x86)\Microsoft\Edge\Application\msedge.exe","$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe","${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe") | Where-Object {Test-Path $_} | Select-Object -First 1
if(!$edge){$edge='msedge.exe'}
Start-Process $edge -ArgumentList '--no-first-run','--no-default-browser-check','--start-maximized','https://www.softwareok.com/?seite=Freeware/Q-Dir'
Start-Sleep 15;Dismiss-Popups
$eh=WinByTitle '*Q-Dir*';if($eh -eq [IntPtr]::Zero){$eh=WinByTitle '*Edge*'}
if($eh -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($eh,3);Front $eh}
Mouse;Shot 'q01-download-page';Log 'q01-download-page'
Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue;Start-Sleep 3

# --- 3. Explorer showing the downloaded installer file ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process explorer.exe -ArgumentList "/select,`"$($exe.FullName)`""
Start-Sleep 6;Dismiss-Popups
$xh=WinByTitle '*qdir*';if($xh -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($xh,3);Front $xh}
Mouse;Shot 'q02-installer-file';Log 'q02-installer-file'

# --- 4. run the installer interactively, capturing every wizard page ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $exe.FullName
$wh=[IntPtr]::Zero;$t=0
while($t -lt 120){Dismiss-Popups;$wh=WinByTitle '*Q-Dir*';if($wh -eq [IntPtr]::Zero){$wh=WinByTitle '*Setup*'};if($wh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no setup window';$tt=Titles;Log ('titles: '+($tt -join ' | '));exit 1}
$tt=Titles;Log ('setup window titles: '+($tt -join ' | '))
Front $wh;Start-Sleep 3
Mouse;Shot 'q03-setup-1';Log 'q03-setup-1'
[System.Windows.Forms.SendKeys]::SendWait('%i');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('%a');Start-Sleep 1
Mouse;Shot 'q04-setup-accepted';Log 'q04-setup-accepted'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3
Mouse;Shot 'q05-setup-2';Log 'q05-setup-2'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3
Mouse;Shot 'q06-setup-3';Log 'q06-setup-3'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 8
Mouse;Shot 'q07-setup-4';Log 'q07-setup-4'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 8
Mouse;Shot 'q08-setup-5';Log 'q08-setup-5'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 8
Mouse;Shot 'q09-setup-6';Log 'q09-setup-6'

# --- 5. first run of Q-Dir (launched by installer or start it) ---
$app="$env:ProgramFiles\Q-Dir\Q-Dir.exe"
if(!(Test-Path $app)){$app=Get-ChildItem "$env:ProgramFiles","${env:ProgramFiles(x86)}" -Recurse -Filter 'Q-Dir.exe' -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName}
$qh=WinByTitle '*Q-Dir*'
if($qh -eq [IntPtr]::Zero -and $app){Log "starting installed app: $app";Start-Process $app}
$t=0
while($t -lt 90){Dismiss-Popups;$qh=WinByTitle '*Q-Dir*';if($qh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($qh -eq [IntPtr]::Zero){Log 'FATAL no Q-Dir window';$tt=Titles;Log ('titles: '+($tt -join ' | '));exit 1}
Front $qh;Start-Sleep 5
Mouse;Shot 'q10-first-run';Log 'q10-first-run'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3
Mouse;Shot 'q11-after-enter';Log 'q11-after-enter'
[System.Windows.Forms.SendKeys]::SendWait('{TAB}');Start-Sleep 1
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3
Mouse;Shot 'q12-after-tab-enter';Log 'q12-after-tab-enter'
$qh2=WinByTitle '*Q-Dir*'
if($qh2 -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($qh2,3);Front $qh2;Start-Sleep 4}
Mouse;Shot 'q13-main-window';Log 'q13-main-window'
$tt=Titles;Log ('final titles: '+($tt -join ' | '))

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
