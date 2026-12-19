# v4: CrystalDiskMark re-launches itself elevated ("[Admin]" in the title), and Windows UIPI drops
#     synthetic mouse input from a non-elevated process - that is why every click in v3 did nothing.
#     The script now re-runs itself elevated, then presses All.
param([string]$WorkDir='')
if($WorkDir){ Set-Location $WorkDir }
$isAdmin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if(-not $isAdmin){
  $a=@('-NoProfile','-ExecutionPolicy','Bypass','-File',('"'+$PSCommandPath+'"'),'-WorkDir',('"'+$PWD.Path+'"'))
  $p=Start-Process powershell -Verb RunAs -ArgumentList $a -PassThru
  if($p){ $null=$p.WaitForExit(1200000) }
  exit
}
# crystaldiskmark-capture.ps1 - real Windows captures for the CrystalDiskMark tutorial.
# Runner: windows-latest, 1024x768. Package comes from winget (SourceForge blocks runners with 403).
# v2: CDM's binary is DiskMark64.exe / DiskMark32.exe, not CrystalDiskMark.exe (v1 died here).
# v3: UIA exposes no buttons, so press All by coordinate at the button centre measured from the
#     real window (47,78 from the window origin); force a repaint after MoveWindow and hide the
#     console so the frame is clean; try several nearby points until the results grid changes.
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool MoveWindow(System.IntPtr h,int x,int y,int w,int ht,bool repaint);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
}
"@
$out="$PWD\cdm-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$log="$out\log.txt"
function Log($m){Add-Content $log "$(Get-Date -Format s) $m"}
function Shot($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose();Log "shot $n"}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}

Log "runner=$env:COMPUTERNAME os=$([System.Environment]::OSVersion.VersionString)"

# ---- 1. official download page, real Edge screenshot ----
$edge=@("C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe","C:\Program Files\Microsoft\Edge\Application\msedge.exe")|Where-Object{Test-Path $_}|Select-Object -First 1
if($edge){
  & $edge --headless=new --disable-gpu --hide-scrollbars --virtual-time-budget=8000 --window-size=1200,900 --screenshot="$out\cdm-01-site.png" "https://crystalmark.info/en/download/" 2>$null
  for($i=0;$i -lt 6;$i++){ if(Test-Path "$out\cdm-01-site.png"){break}; Start-Sleep 3 }
  Log "site shot exists=$([bool](Test-Path "$out\cdm-01-site.png"))"
}else{Log 'FATAL msedge not found'}

# ---- 2. install CrystalDiskMark from winget (official package) ----
winget install --id CrystalDewWorld.CrystalDiskMark -e --silent --accept-package-agreements --accept-source-agreements 2>&1 | Tee-Object -FilePath "$out\winget.txt" | Out-Null
Start-Sleep 5
$roots=@("$env:ProgramFiles","${env:ProgramFiles(x86)}","$env:LOCALAPPDATA\Programs","$env:LOCALAPPDATA\Microsoft\WinGet\Packages","$env:ProgramData")
$cands=@()
foreach($r in $roots){
  if($r -and (Test-Path $r)){
    foreach($f in @('DiskMark*.exe','CrystalDiskMark*.exe')){
      $cands += Get-ChildItem $r -Recurse -Filter $f -ErrorAction SilentlyContinue | Where-Object{$_.Name -notmatch 'unins|setup'}
    }
  }
}
Log "exe candidates: $(($cands | ForEach-Object{$_.FullName}) -join ' ; ')"
$exe=$cands | Where-Object{$_.Name -match '^(DiskMark|CrystalDiskMark)(64)?\.exe$'} | Select-Object -First 1
if(!$exe){$exe=$cands | Select-Object -First 1}
if(!$exe){Log 'FATAL CrystalDiskMark exe not found after winget';exit 1}
Log "exe=$($exe.FullName) ver=$($exe.VersionInfo.FileVersion)"

# ---- 3. launch, park the window at a fixed rect for stable crops ----
$p=Start-Process $exe.FullName -PassThru
Start-Sleep 8
$h=$p.MainWindowHandle
if($h -eq 0){Start-Sleep 6;$p.Refresh();$h=$p.MainWindowHandle}
if($h -eq 0){Log 'FATAL no main window';exit 1}
[U32]::MoveWindow($h,10,10,900,700,$true)|Out-Null
Front $h
Start-Sleep 1
$null=[U32]::ShowWindow($h,6); Start-Sleep 1; $null=[U32]::ShowWindow($h,9); Start-Sleep 1
$con=(Get-Process -Id $PID).MainWindowHandle
if($con -ne 0 -and $con -ne $h){$null=[U32]::ShowWindow($con,6); Log 'console minimized'}
Front $h
Start-Sleep 2
Shot 'cdm-02-app'

# ---- 4. find and press the All button (UIA first, coordinate fallback) ----
$root=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$btns=@()
try{
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)
  $btns=$root.FindAll([System.Windows.Automation.TreeScope]::Descendants,$c)
}catch{Log "uia buttons error $($_.Exception.Message)"}
$names=@();foreach($b in $btns){$names+=$b.Current.Name}
Log "uia buttons: $($names -join ' | ')"
$all=$btns|Where-Object{$_.Current.Name -eq 'All'}|Select-Object -First 1
$r=New-Object U32+RECT;[U32]::GetWindowRect($h,[ref]$r)|Out-Null
Log "window rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
$pre=HashCrop(($r.Left+120),($r.Top+120),560,420)
$started=$false
$points=@(@(47,78),@(57,88),@(40,80),@(60,95))
if($all){
  Log "All button rect=$($all.Current.BoundingRectangle)"
  try{$all.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke();Log 'invoked All via UIA'}catch{Log "invoke failed $($_.Exception.Message)"}
  Start-Sleep 8
  $post=HashCrop(($r.Left+120),($r.Top+120),560,420)
  $started=($pre -ne $post); Log "grid changed after uia=$started"
}
if(-not $started){
  foreach($pt in $points){
    $x=$r.Left+$pt[0]; $y=$r.Top+$pt[1]
    Log "coordinate click at $x,$y"
    ClickAt $x $y
    Start-Sleep 6
    $post=HashCrop(($r.Left+120),($r.Top+120),560,420)
    $started=($pre -ne $post); Log "grid changed=$started"
    if($started){break}
  }
}
Shot 'cdm-03-running'

# ---- 5. wait for the run to finish (grid stable for 3 checks after changing) ----
$stable=0;$last=$post;$elapsed=0
while($elapsed -lt 600){
  Start-Sleep 20;$elapsed+=20
  $cur=HashCrop(($r.Left+120),($r.Top+120),560,420)
  if($cur -ne $last){$started=$true;$stable=0}else{$stable++}
  $last=$cur
  if($started -and $stable -ge 3){Log "test finished after ~$elapsed s";break}
}
Start-Sleep 3
Shot 'cdm-04-results'

# ---- 6. log every text element so the numbers can be checked without guessing ----
try{
  $tc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Text)
  $texts=$root.FindAll([System.Windows.Automation.TreeScope]::Descendants,$tc)
  foreach($t in $texts){ if($t.Current.Name){Log "txt: $($t.Current.Name)"} }
}catch{Log "uia text error $($_.Exception.Message)"}
try{
  $cc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::ComboBox)
  $cbs=$root.FindAll([System.Windows.Automation.TreeScope]::Descendants,$cc)
  foreach($cb in $cbs){
    $v=''
    try{$v=$cb.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value}catch{}
    Log "combo: $($cb.Current.Name) = $v"
  }
}catch{Log "uia combo error $($_.Exception.Message)"}
Log 'done'
