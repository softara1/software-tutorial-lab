# heidisql-capture.ps1 - capture HeidiSQL 12.23 session manager + app for cover refresh on a GH Actions runner.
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
$out="$PWD\heidisql-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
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

# --- 1. download the official 12.23 installer ---
$url='https://www.heidisql.com/installers/HeidiSQL_12.23.0.7453_Setup.exe'
$exe="$PWD\HeidiSQL_Setup.exe"
Invoke-WebRequest $url -OutFile $exe -UseBasicParsing -TimeoutSec 600
$fv=(Get-Item $exe).VersionInfo.ProductVersion;Log "installer product version=$fv"

# --- 2. silent install (Inno Setup) ---
Start-Process $exe -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -Wait
$app="$env:ProgramFiles\HeidiSQL\heidisql.exe";$t=0
while(!(Test-Path $app) -and $t -lt 120){Dismiss-Popups;Start-Sleep 3;$t+=3}
if(!(Test-Path $app)){Log 'FATAL heidisql.exe not found after install';exit 1}
$av=(Get-Item $app).VersionInfo.ProductVersion;Log "installed heidisql.exe version=$av"

# --- 3. launch: session manager appears on first run ---
$sh.MinimizeAll();Start-Sleep 2;Dismiss-Popups
Start-Process $app
$wh=[IntPtr]::Zero;$t=0
while($t -lt 90){Dismiss-Popups;$wh=WinByTitle '*Session*manager*';if($wh -eq [IntPtr]::Zero){$wh=WinByTitle '*HeidiSQL*'};if($wh -ne [IntPtr]::Zero){break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Log 'FATAL no HeidiSQL window';exit 1}
Start-Sleep 6;Dismiss-Popups;Front $wh
Mouse;Shot 'h1-session-manager';Log 'h1-session-manager'

# --- 4. main window behind the dialog (new session row selected, just show UI) ---
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
$mw=WinByTitle '*HeidiSQL*'
if($mw -ne [IntPtr]::Zero){$null=[U32]::ShowWindow($mw,3);Front $mw;Mouse;Shot 'h2-main';Log 'h2-main'}

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
