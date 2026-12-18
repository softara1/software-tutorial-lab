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
$work='C:\demo';$bin='C:\et'
New-Item -ItemType Directory -Force $work|Out-Null
Get-ChildItem $work -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $bin|Out-Null
Set-Location $work
# Explorer should show the real names, so file name extensions stay visible
try{Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name HideFileExt -Value 0}catch{}

# ---- 1. the tool itself ----
# exiftool.org links its Windows zip to SourceForge, which answers GitHub runners with 403,
# so the Windows copy comes from CPAN (Image::ExifTool) on Strawberry Perl. Recorded in the log.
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
$exe = "$bin\exiftool.cmd"
Set-Content -Path $exe -Encoding ASCII -Value ('@"' + $perlExe + '" "' + $etScript + '" %*')
if(!(Test-Path $exe)){Log 'FATAL exiftool wrapper missing';exit 1}
Log "ver=$(& $exe -ver)"

# ---- 2. a synthetic photo, then GPS added with exiftool itself ----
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
$bmp.Save("$work\original.jpg",[Drawing.Imaging.ImageFormat]::Jpeg)
$bmp.Dispose()
& $exe -overwrite_original -Make=SampleCam -Model=Demo '-GPSLatitude=24.4539' '-GPSLatitudeRef=N' '-GPSLongitude=54.3773' '-GPSLongitudeRef=E' "$work\original.jpg" | Out-Null
$h0=(Get-FileHash "$work\original.jpg" -Algorithm SHA256).Hash
Log "original sha256 before=$h0"
Log "seed gps=$(& $exe -G1 -a -s -GPS:all "$work\original.jpg" | Out-String)"

# ---- 3. Explorer on the working folder ----
Start-Process explorer.exe -ArgumentList $work
Start-Sleep 5
$eh=[IntPtr]::Zero;$t=0
while($t -lt 60){$h=[WinEnum]::Find('demo');if($h -ne [IntPtr]::Zero){$eh=$h;break};Start-Sleep 2;$t+=2}
if($eh -eq [IntPtr]::Zero){Log ("no explorer window; visible: " + [WinEnum]::All())}
if($eh -ne [IntPtr]::Zero){$null=[U32]::MoveWindow($eh,20,20,960,600,$true);Front $eh;Start-Sleep 2}
Mouse;Shot 'a0-folder';Log 'a0-folder'

# ---- 4. PowerShell in the working folder, exiftool on PATH, title set before the prompt ----
$cmd = "`$env:PATH='$work\bin;'+`$env:PATH; Set-Location '$work'; `$Host.UI.RawUI.WindowTitle='ExifTool - GPS removal'"
Start-Process powershell.exe -WindowStyle Normal -ArgumentList '-NoExit','-NoLogo','-Command',$cmd | Out-Null
Start-Sleep 10
$ph=[IntPtr]::Zero
$cp=Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Sort-Object StartTime -Descending | Select-Object -First 1
if($cp){$ph=$cp.MainWindowHandle}
if($ph -eq [IntPtr]::Zero){
 # Server 2025 may hand the console to a terminal host, so process handles stay zero.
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
 if($ph -eq [IntPtr]::Zero){ Log ("visible windows: " + [WinEnum]::All()) }
}
if($ph -eq [IntPtr]::Zero){ Log 'FATAL no console window'; exit 1 }
Log "console hwnd=$ph"
$null=[U32]::MoveWindow($ph,0,0,1016,700,$true);$null=[U32]::ShowWindow($ph,3);Front $ph;Start-Sleep 2
function Cmd($text){[System.Windows.Forms.SendKeys]::SendWait($text);Start-Sleep -Milliseconds 400;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3}

# a1: the version, from a clean screen so nothing of the setup shows
Cmd 'cls'
Cmd 'exiftool -ver'
Mouse;Shot 'a1-version';Log 'a1-version'

# a2: what the original carries before it is shared
Cmd 'exiftool -G1 -a -s -Make -GPS:all original.jpg'
Mouse;Shot 'a2-original-gps';Log 'a2-original-gps'

# a3: write a copy without the GPS group, original untouched
Cmd 'exiftool -gps:all= -o clean.jpg original.jpg'
Mouse;Shot 'a3-clean';Log 'a3-clean'

# a4: the copy answers with nothing
Cmd 'exiftool -G1 -a -s -Make -GPS:all clean.jpg'
Mouse;Shot 'a4-clean-gps';Log 'a4-clean-gps'

# a5: the whole tag list of the copy, from the top of a cleared screen
Cmd 'cls'
Cmd 'exiftool -G1 -a -s clean.jpg'
Mouse;Shot 'a5-alltags';Log 'a5-alltags'

# ---- 5. the copy kept the pixels and the original was not touched ----
$h1=(Get-FileHash "$work\original.jpg" -Algorithm SHA256).Hash
Log "original sha256 after=$h1 same=$($h0 -eq $h1)"
function PixHash($p){
 $img=[Drawing.Image]::FromFile($p);$bmp=New-Object Drawing.Bitmap $img;$w=$bmp.Width;$h=$bmp.Height
 $rect=New-Object Drawing.Rectangle 0,0,$w,$h
 $d=$bmp.LockBits($rect,[Drawing.Imaging.ImageLockMode]::ReadOnly,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
 $bytes=New-Object byte[] ($d.Stride*$h);[Runtime.InteropServices.Marshal]::Copy($d.Scan0,$bytes,0,$bytes.Length);$bmp.UnlockBits($d)
 $sha=[Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
 $bmp.Dispose();$img.Dispose()
 return ("{0}x{1} {2}" -f $w,$h,[BitConverter]::ToString($sha))
}
$po=PixHash "$work\original.jpg";Log "pixels original=$po"
$pc=PixHash "$work\clean.jpg";Log "pixels clean=$pc"
Log "pixels same=$($po -eq $pc)"

# ---- 6. both files in Explorer ----
$eh2=[WinEnum]::Find('demo')
if($eh2 -eq [IntPtr]::Zero){$eh2=$eh}
if($eh2 -ne [IntPtr]::Zero){
 # tuck the console away so the Explorer frame carries only the folder
 $null=[U32]::ShowWindow($ph,6);Start-Sleep 2
 $null=[U32]::ShowWindow($eh2,9);$null=[U32]::MoveWindow($eh2,40,40,930,620,$true)
 $null=[U32]::SetForegroundWindow($eh2);Start-Sleep 4
}else{Log ("no explorer window at the end; visible: " + [WinEnum]::All())}
Mouse;Shot 'a6-both-files';Log 'a6-both-files'

# sidecars so the workflow can carry the shots even if the git push fails
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
