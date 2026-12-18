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

$work="$PWD\exiftool-work";New-Item -ItemType Directory -Force $work|Out-Null
Set-Location $work

# ---- 1. official package from exiftool.org (name read from the live page, never hardcoded) ----
try{
  $page=(Invoke-WebRequest 'https://exiftool.org/' -UseBasicParsing -UserAgent 'Mozilla/5.0' -TimeoutSec 300).Content
  # The page prints the file name but links it off-site (SourceForge today), so read the href and never compose the URL.
  $m=[regex]::Match($page,'href="([^"]*exiftool-[\d.]+_64\.zip[^"]*)"')
  if(!$m.Success){Log 'FATAL zip link not found on exiftool.org';exit 1}
  $zipUrl=$m.Groups[1].Value
  if($zipUrl -notmatch '^https?://'){ $zipUrl = 'https://exiftool.org/' + $zipUrl.TrimStart('/') }
  $zipName=[regex]::Match($zipUrl,'exiftool-[\d.]+_64\.zip').Value
  if(!$zipName){ Log 'FATAL zip name not parseable from link'; exit 1 }
  Log "zip=$zipName url=$zipUrl"
  $ua='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/141.0 Safari/537.36'
  $hdr=@{ 'Referer'='https://exiftool.org/' }
  $alts=@($zipUrl, "https://downloads.sourceforge.net/project/exiftool/$zipName", "https://exiftool.org/$zipName")
  $ok=$false
  foreach($u in $alts){
    try{
      Invoke-WebRequest $u -OutFile "$work\$zipName" -UseBasicParsing -UserAgent $ua -Headers $hdr -TimeoutSec 600 -MaximumRedirection 10
      if((Get-Item "$work\$zipName").Length -gt 1000000){ Log "downloaded from $u"; $ok=$true; break }
      Log "too small from $u"
    }catch{ Log "download failed $u :: $($_.Exception.Message)" }
  }
  if(-not $ok){ Log 'FATAL all download sources failed'; exit 1 }
  Log "sha256=$((Get-FileHash "$work\$zipName" -Algorithm SHA256).Hash.ToLower())"
  Expand-Archive "$work\$zipName" -DestinationPath "$work\exiftool" -Force
}catch{Log "FATAL download $($_.Exception.Message)";exit 1}
$exeSrc=(Get-ChildItem "$work\exiftool" -Recurse -Filter 'exiftool(-k).exe' | Select-Object -First 1).FullName
if(!$exeSrc){$exeSrc=(Get-ChildItem "$work\exiftool" -Recurse -Filter '*.exe' | Select-Object -First 1).FullName}
Copy-Item $exeSrc "$work\exiftool\exiftool.exe" -Force
$exe="$work\exiftool\exiftool.exe"
if(!(Test-Path $exe)){Log 'FATAL exiftool.exe missing';exit 1}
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
& $exe -overwrite_original -Make=SampleCam -Model=Demo -GPSLatitude=24.4539 -GPSLatitudeRef=N -GPSLongitude=54.3773 -GPSLongitudeRef=E "$work\sample.jpg" | Out-Null
Log "sample tags=$(& $exe -G1 -a -s -Make -GPS:all "$work\sample.jpg" | Out-String)"

# ---- 3. Explorer on the folder ----
Start-Process explorer.exe -ArgumentList $work
Start-Sleep 5
$eh=[IntPtr]::Zero;$t=0
while($t -lt 60){$p=Get-Process explorer -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowHandle -ne [IntPtr]::Zero}|Select-Object -First 1;if($p){$eh=$p.MainWindowHandle;break};Start-Sleep 2;$t+=2}
if($eh -ne [IntPtr]::Zero){$null=[U32]::MoveWindow($eh,20,20,960,600,$true);Front $eh;Start-Sleep 2}
# open the exiftool folder so exiftool.exe and exiftool_files are visible next to the image
Mouse;Shot 'a0-folder';Log 'a0-folder'

# ---- 4. PowerShell at the exiftool folder ----
$ps=Start-Process powershell.exe -ArgumentList '-NoExit','-NoLogo','-Command',"Set-Location '$work\exiftool'; `$Host.UI.RawUI.WindowTitle='ExifTool'|Out-Null" -PassThru
Start-Sleep 6
$ph=[IntPtr]::Zero;$t=0
while($t -lt 60){$p=Get-Process -Id $ps.Id -ErrorAction SilentlyContinue;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$ph=$p.MainWindowHandle;break};Start-Sleep 2;$t+=2}
if($ph -eq [IntPtr]::Zero){Log 'FATAL no console window';exit 1}
$null=[U32]::MoveWindow($ph,10,10,1000,700,$true);Front $ph;Start-Sleep 2
function Cmd($text){[System.Windows.Forms.SendKeys]::SendWait($text);Start-Sleep -Milliseconds 300;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Start-Sleep 3}

# a1: prove the executable runs from its folder
Cmd '.\exiftool.exe -ver'
Mouse;Shot 'a1-version';Log 'a1-version'

# a2/a3: inspect before sharing (GPS tags plus Make)
Cmd '.\exiftool.exe -G1 -a -s -Make -GPS:all ..\sample.jpg'
Mouse;Shot 'a2-check-out';Log 'a2-check-out'

# a4: write a new file without the GPS group, original untouched
Cmd '.\exiftool.exe -gps:all= -o ..\share.jpg ..\sample.jpg'
Mouse;Shot 'a3-strip-out';Log 'a3-strip-out'

# a5: verify the new file
Cmd '.\exiftool.exe -G1 -a -s -Make -GPS:all ..\share.jpg'
Mouse;Shot 'a4-verify-out';Log 'a4-verify-out'

# a6: every tag in the new file (GPS is not the only way a place can show)
Cmd '.\exiftool.exe -G1 -a -s ..\share.jpg'
Mouse;Shot 'a5-alltags-out';Log 'a5-alltags-out'

# ---- 5. both files side by side in Explorer ----
Start-Sleep 2
if($eh -ne [IntPtr]::Zero){Front $eh;Start-Sleep 2}
Mouse;Shot 'a6-both-files';Log 'a6-both-files'

# sidecars so the workflow log can carry the shots if the git push fails
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
