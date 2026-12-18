# exiftool-capture.ps1 - real Windows captures for the ExifTool GPS tutorial.
# Runner: windows-latest, 1024x768, Test Mode watermark bottom-right (windows stay clear of it).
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
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}

$work=Join-Path $env:USERPROFILE 'Pictures\exiftool-demo';New-Item -ItemType Directory -Force $work|Out-Null
Set-Location $work

# ---- 1. the tool itself ----
# exiftool.org now links its Windows zip to SourceForge, which answers GitHub runners with 403,
# so the Windows copy comes from CPAN (Image::ExifTool) on Strawberry Perl. Recorded in the log and on screen.
Log 'source=CPAN Image::ExifTool on Strawberry Perl (exiftool.org zip is SourceForge-hosted and returns 403 to runners)'
$env:PERL_MM_USE_DEFAULT='1'
$installed=$false
if(Get-Command cpanm -ErrorAction SilentlyContinue){
  try{
    $cpanlog = & cpanm --notest Image::ExifTool 2>&1 | Out-String
    $installed=$true
    ($cpanlog -split "`n") | Where-Object { $_ -match '\S' } | Select-Object -Last 6 | ForEach-Object { Log ("cpanm: " + $_.Trim()) }
  }catch{ Log "cpanm failed: $($_.Exception.Message)" }
}
if(-not $installed){
  Log 'cpanm unavailable; falling back to perl -MCPAN'
  try{
    $cpanlog = & perl -MCPAN -e "install Image::ExifTool" 2>&1 | Out-String
    ($cpanlog -split "`n") | Where-Object { $_ -match '\S' } | Select-Object -Last 6 | ForEach-Object { Log ("cpan: " + $_.Trim()) }
  }catch{ Log "FATAL cpan $($_.Exception.Message)"; exit 1 }
}
$perlExe = (Get-Command perl.exe -ErrorAction SilentlyContinue).Source
if(-not $perlExe){ $perlExe = 'C:\Strawberry\perl\bin\perl.exe' }
$etScript = @('C:\Strawberry\perl\site\bin\exiftool','C:\Strawberry\perl\bin\exiftool') | Where-Object { Test-Path $_ } | Select-Object -First 1
if(-not $etScript){
  $etScript = (Get-ChildItem 'C:\Strawberry' -Recurse -Filter 'exiftool' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '\\bin\\' } | Select-Object -First 1).FullName
}
if(-not $etScript){ Log 'FATAL exiftool script not found after cpanm'; exit 1 }
Log "perl=$perlExe script=$etScript"
New-Item -ItemType Directory -Force "$work\exiftool" | Out-Null
$exe = "$work\exiftool\exiftool.cmd"
Set-Content -Path $exe -Encoding ASCII -Value ('@"' + $perlExe + '" "' + $etScript + '" %*')
if(!(Test-Path $exe)){Log 'FATAL exiftool wrapper missing';exit 1}
Log "ver=$(& $exe -ver)"

# ---- 2. a synthetic photo, then fake GPS added with exiftool itself ----
Add-Type -AssemblyName System.Drawing
$bmp=New-Object Drawing.Bitmap 1400,900
$g=[Drawing.Graphics]::FromImage($bmp)
$sky=New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Point(0,0)),(New-Object Drawing.Point(0,900)),([Drawing.Color]::FromArgb(96,164,222)),([Drawing.Color]::FromArgb(214,232,244)))
$g.FillRectangle($sky,0,0,1400,900)
$g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255,236,178))),1020,120,190,190)
$hill=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(86,122,74))
$g.FillEllipse($hill,-320,560,1200,700)
$g.FillEllipse($hill,520,600,1300,700)
$sand=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(196,168,116))
$g.FillRectangle($sand,0,780,1400,120)
$g.Dispose()
$bmp.Save("$work\sample.jpg",[Drawing.Imaging.ImageFormat]::Jpeg)
$bmp.Dispose()
& $exe -overwrite_original -Make=SampleCam -Model=Demo '-GPSLatitude=24.4539' '-GPSLatitudeRef=N' '-GPSLongitude=54.3773' '-GPSLongitudeRef=E' "$work\sample.jpg" | Out-Null
Log "sample tags=$(& $exe -G1 -a -s -Make -GPS:all "$work\sample.jpg" | Out-String)"

# ---- 3. Explorer on the folder ----
Start-Process explorer.exe -ArgumentList $work
Start-Sleep 5
$eh=[IntPtr]::Zero;$t=0
while($t -lt 60){$p=Get-Process explorer -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowHandle -ne [IntPtr]::Zero}|Select-Object -First 1;if($p){$eh=$p.MainWindowHandle;break};Start-Sleep 2;$t+=2}
if($eh -ne [IntPtr]::Zero){$null=[U32]::MoveWindow($eh,20,20,960,600,$true);Front $eh;Start-Sleep 2}
# open the exiftool folder so the exiftool wrapper sits next to the image
Mouse;Shot 'a0-folder';Log 'a0-folder'

# ---- 4. PowerShell at the exiftool folder ----
Start-Process powershell.exe -WindowStyle Normal -ArgumentList '-NoExit','-NoLogo','-Command',"Set-Location '$work\exiftool'; `$Host.UI.RawUI.WindowTitle='ExifTool'|Out-Null" | Out-Null
Start-Sleep 8
$ph=[IntPtr]::Zero;$t=0;$cp=$null
while($t -lt 90){
  $cp=Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Sort-Object StartTime -Descending | Select-Object -First 1
  if($cp){$ph=$cp.MainWindowHandle;break}
  Start-Sleep 3;$t+=3
}
if($ph -eq [IntPtr]::Zero){
  # Server 2025 may hand the console to a terminal host, so process handles stay zero.
  # Enumerate visible top-level windows and match the title we set.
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
"@ -ErrorAction SilentlyContinue
  $t=0
  while($t -lt 60){ $h=[WinEnum]::Find('ExifTool'); if($h -eq [IntPtr]::Zero){ $h=[WinEnum]::Find('Windows Terminal') }; if($h -ne [IntPtr]::Zero){$ph=$h;break}; Start-Sleep 3;$t+=3 }
  Log "console by title hwnd=$ph"
  if($ph -eq [IntPtr]::Zero){ Log ("visible windows: " + [WinEnum]::All()) }
}
if($ph -eq [IntPtr]::Zero){
  Log 'FATAL no console window'
  exit 1
}
Log "console hwnd=$ph"
$null=[U32]::MoveWindow($ph,0,0,1024,740,$true);$null=[U32]::ShowWindow($ph,3);Front $ph;Start-Sleep 2
function Cmd($text){[System.Windows.Forms.SendKeys]::SendWait($text);Start-Sleep -Milliseconds 300;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3}

# a1: clean title, then prove the executable runs from its folder
Cmd '$Host.UI.RawUI.WindowTitle="ExifTool - GPS removal"'
Start-Sleep 1
Cmd '.\exiftool -ver'
Mouse;Shot 'a1-version';Log 'a1-version'

# a2/a3: inspect before sharing (GPS tags plus Make)
Cmd '.\exiftool -G1 -a -s -Make -GPS:all ..\sample.jpg'
Mouse;Shot 'a2-check-out';Log 'a2-check-out'

# a4: write a new file without the GPS group, original untouched
Cmd '.\exiftool -gps:all= -o ..\share.jpg ..\sample.jpg'
Mouse;Shot 'a3-strip-out';Log 'a3-strip-out'

# a5: verify the new file
Cmd '.\exiftool -G1 -a -s -Make -GPS:all ..\share.jpg'
Mouse;Shot 'a4-verify-out';Log 'a4-verify-out'

# a6: every tag in the new file (GPS is not the only way a place can show)
Cmd '.\exiftool -G1 -a -s ..\share.jpg'
Mouse;Shot 'a5-alltags-out';Log 'a5-alltags-out'

# ---- 5. both files side by side in Explorer ----
Start-Sleep 2
if($eh -ne [IntPtr]::Zero){Front $eh;Start-Sleep 2}
Mouse;Shot 'a6-both-files';Log 'a6-both-files'

# sidecars so the workflow log can carry the shots if the git push fails
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
