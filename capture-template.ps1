# capture-template.ps1 - generic Windows app capture for the tutorial pipeline.
# Copy to <app>-capture.ps1, fill the TODO sections, pair with .github/workflows/<app>-capture.yml
# (copy bleachbit-capture.yml: change name, trigger path filter, and the git add line).
# Runner facts: windows-latest, screen 1024x768, Test Mode watermark bottom-right (keep the
# app window away from that corner or crop/patch it in the finisher), first-run popups appear.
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
# TODO: rename the output folder after the app
$out="$PWD\APPNAME-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function RectOf($h){$r=New-Object U32+RECT;$hr=[U32]::DwmGetWindowAttribute($h,9,[ref]$r,[Runtime.InteropServices.Marshal]::SizeOf([type][U32+RECT]));if($hr -eq 0 -and $r.Right -gt $r.Left){return $r};$r2=New-Object U32+RECT;$ok=[U32]::GetWindowRect($h,[ref]$r2);if($ok -and $r2.Right -gt $r2.Left){return $r2};return $null}
# HashCrop: verify a click changed the screen. Identical hashes before/after = the click did nothing.
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}

# --- TODO 1: get the app from its OFFICIAL vendor URL. Prefer a portable zip (no UAC); ---
# --- fallback: silent installer (log SHA256 of whatever you download). ---
$appExe=$null
# $zip="$PWD\APPNAME-portable.zip"
# Invoke-WebRequest 'https://OFFICIAL-URL' -OutFile $zip -UseBasicParsing -UserAgent 'Mozilla/5.0' -TimeoutSec 300
# Log "sha256=$((Get-FileHash $zip -Algorithm SHA256).Hash.ToLower())"
# Expand-Archive $zip -DestinationPath "$PWD\APPNAME-portable" -Force
# $appExe=(Get-ChildItem "$PWD\APPNAME-portable" -Recurse -Filter APPNAME.exe | Select-Object -First 1).FullName
if(!$appExe){Log 'FATAL app exe not found';exit 1}

# --- TODO 2 (optional): seed any data the tutorial needs (files to clean, documents to open). ---

# --- launch and grab the window handle (re-find by title pattern if the app re-spawns) ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $appExe
# TODO: process name / window title pattern
$wh=[IntPtr]::Zero;$t=0
while($t -lt 180){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like '*APPNAME*'} | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$wh=$p.MainWindowHandle;break};Start-Sleep 3;$t+=3}
if($wh -eq [IntPtr]::Zero){Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"};exit 1}
Start-Sleep 8
[System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 1   # dismiss first-run hints
Front $wh
# All click coordinates computed from the LIVE window rect (apps re-center themselves).
function P($dx,$dy){$rr=RectOf $script:wh;if(!$rr){Log 'FATAL no window rect';exit 1};return @([int]($rr.Left+$dx),[int]($rr.Top+$dy))}

# --- TODO 3: the steps. Pattern per step: ---
# $c=P <x> <y>; $h0=HashCrop ($c[0]) ($c[1]) 300 300
# ClickAt $c[0] $c[1]; Start-Sleep 2
# $h1=HashCrop ($c[0]) ($c[1]) 300 300
# if($h1 -eq $h0){Log 'retry';ClickAt $c[0] $c[1];Start-Sleep 2}
# Mouse;Shot 'aN-name';Log 'aN-name'
Mouse;Shot 'a0-main';Log 'a0-main'

# base64 sidecars let the workflow log carry the shots if the git push fails
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
