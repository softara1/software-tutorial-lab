# exiftool-capture.ps1 - real Windows captures for the ExifTool GPS tutorial.
# Runner: windows-latest, 1024x768. Short working path so every command fits on screen.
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
 [DllImport("user32.dll")]public static extern bool MoveWindow(System.IntPtr h,int x,int y,int w,int ht,bool repaint);
 [DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(System.IntPtr h, int attr, out RECT r, int size);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
}
"@
$out="$PWD\exiftool-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,760)}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}

Add-Type @"
using System;using System.Text;using System.Runtime.InteropServices;using System.Collections.Generic;
public class WinEnum{
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public static IntPtr Find(string needle){
 IntPtr found=IntPtr.Zero;
 EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var sb=new StringBuilder(512); GetWindowText(h,sb,512); var t=sb.ToString(); if(t.IndexOf(needle,StringComparison.OrdinalIgnoreCase)>=0){found=h;return false;} return true;}, IntPtr.Zero);
 return found;
 }
 public static string All(){
 var o=new List<string>();
 EnumWindows((h,l)=>{ if(IsWindowVisible(h)){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); var t=sb.ToString(); if(t.Length>0) o.Add(t);} return true;}, IntPtr.Zero);
 return string.Join(" | ", o);
 }
}
"@
$work='C:\demo'
New-Item -ItemType Directory -Force $work|Out-Null
Get-ChildItem $work -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Set-Location $work
try{Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name HideFileExt -Value 0}catch{}

# ---- 1. PowerShell 7 from the official release page ----
Log 'source=GitHub PowerShell/PowerShell release v7.7.1 (win-x64 zip)'
$url='https://github.com/PowerShell/PowerShell/releases/download/v7.7.1/PowerShell-7.7.1-win-x64.zip'
$zip="$env:TEMP\ps7.zip"
try{ Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing; Log "downloaded zip=$((Get-Item $zip).Length) bytes" }catch{ Log "FATAL download $($_.Exception.Message)"; exit 1 }
$dest='C:\ps7'
if(Test-Path $dest){Remove-Item $dest -Recurse -Force}
Expand-Archive -Path $zip -DestinationPath $dest -Force
$pwsh="$dest\pwsh.exe"
if(!(Test-Path $pwsh)){Log 'FATAL pwsh.exe missing';exit 1}
Log "pwsh=$pwsh"
Log "ver=$(& $pwsh -NoLogo -Command '$PSVersionTable.PSVersion.ToString()')"

# a small set of files so a listing command has something real to show
foreach($n in 'notes.txt','report.csv','todo.md'){ Set-Content -Path "$work\$n" -Value "sample" -Encoding UTF8 }
Set-Content -Path "$work\notes.txt" -Value ("عوض تك" + [Environment]::NewLine + "PowerShell 7 demo") -Encoding UTF8

# ---- 2. a console running PowerShell 7 ----
$cmd = "`$env:PATH='$dest;'+`$env:PATH; Set-Location '$work'; `$Host.UI.RawUI.WindowTitle='PowerShell 7 - نسخة'"
Start-Process $pwsh -ArgumentList '-NoLogo','-NoExit','-Command',$cmd | Out-Null
Start-Sleep 10
$ph=[IntPtr]::Zero
$cp=Get-Process pwsh -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Select-Object -First 1
if($cp){$ph=$cp.MainWindowHandle}
if($ph -eq [IntPtr]::Zero){
 $t=0
 while($t -lt 60){ $h=[WinEnum]::Find('PowerShell 7'); if($h -eq [IntPtr]::Zero){ $h=[WinEnum]::Find('PowerShell') }; if($h -ne [IntPtr]::Zero){$ph=$h;break}; Start-Sleep 3;$t+=3 }
 if($ph -eq [IntPtr]::Zero){ Log ("visible windows: " + [WinEnum]::All()) }
}
if($ph -eq [IntPtr]::Zero){ Log 'FATAL no console window'; exit 1 }
Log "console hwnd=$ph"
$null=[U32]::MoveWindow($ph,0,0,1016,700,$true);$null=[U32]::ShowWindow($ph,3);Front $ph;Start-Sleep 2
function Cmd($text){[System.Windows.Forms.SendKeys]::SendWait($text);Start-Sleep -Milliseconds 400;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3}

Cmd 'cls'
Cmd '$PSVersionTable.PSVersion'
Mouse;Shot 'a1-version';Log 'a1-version'

Cmd 'Get-ChildItem -File | Select-Object Name,Length'
Mouse;Shot 'a2-listing';Log 'a2-listing'

Cmd 'Get-Content .\notes.txt'
Mouse;Shot 'a3-content';Log 'a3-content'

Cmd 'Get-ChildItem -File | Measure-Object -Property Length -Sum'
Mouse;Shot 'a4-measure';Log 'a4-measure'

Cmd 'cls'
Cmd '$PSVersionTable | Format-List'
Mouse;Shot 'a5-psversiontable';Log 'a5-psversiontable'

Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
