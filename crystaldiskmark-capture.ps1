# crystaldiskmark-capture.ps1 - real Windows captures for the CrystalDiskMark tutorial.
# Runner: windows-latest, 1024x768. Package comes from winget (SourceForge blocks runners with 403).
# v1 died on the exe name (DiskMark64.exe). v2/v3 pressed All by coordinate and nothing happened.
# v4 re-ran elevated. v5 found the All button as a real child Button window and pressed it with
# window messages (synthetic mouse clicks never reached it). v7 waits on CrystalDiskMark's own
# DiskSpd child process and keeps a shot every two minutes. v8 presses the button four ways
# (UIA invoke, BM_CLICK, WM_COMMAND, parent mouse messages) and reads the app's CPU time as proof.
# window message to the child control, BM_CLICK, and a real mouse click after AppActivate.
param([string]$WorkDir='')
if($WorkDir){ Set-Location $WorkDir }
$isAdmin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if(-not $isAdmin){
  $a=@('-NoProfile','-ExecutionPolicy','Bypass','-File',('"'+$PSCommandPath+'"'),'-WorkDir',('"'+$PWD.Path+'"'))
  $p=Start-Process powershell -Verb RunAs -ArgumentList $a -PassThru
  if($p){ $null=$p.WaitForExit(1200000) }
  exit
}
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;using System.Text;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h, int c);
 [DllImport("user32.dll")]public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool repaint);
 [DllImport("user32.dll")]public static extern IntPtr WindowFromPoint(POINT p);
 [DllImport("user32.dll")]public static extern bool ScreenToClient(IntPtr h, ref POINT p);
 [DllImport("user32.dll", CharSet=CharSet.Auto)]public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll", CharSet=CharSet.Auto)]public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")]public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
 [DllImport("user32.dll")]public static extern int GetDlgCtrlID(IntPtr h);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
 public struct POINT{public int X;public int Y;}
}
"@
$out="$PWD\cdm-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$log="$out\log.txt"
function Log($m){Add-Content $log "$(Get-Date -Format s) $m"}
function Shot($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose();Log "shot $n"}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 1}
function MsgClick($x,$y){
  $pt=New-Object U32+POINT; $pt.X=$x; $pt.Y=$y
  $ch=[U32]::WindowFromPoint($pt)
  $sb=New-Object System.Text.StringBuilder 256; [U32]::GetClassName($ch,$sb,256)|Out-Null; $cls=$sb.ToString()
  $sb2=New-Object System.Text.StringBuilder 256; [U32]::GetWindowText($ch,$sb2,256)|Out-Null; $txt=$sb2.ToString()
  Log "under $x,$y -> hwnd=$ch class=$cls text=$txt"
  if($cls -eq 'Button'){ [U32]::SendMessage($ch,0x00F5,[IntPtr]::Zero,[IntPtr]::Zero)|Out-Null; Log 'sent BM_CLICK' }
  $cp=New-Object U32+POINT; $cp.X=$x; $cp.Y=$y
  [U32]::ScreenToClient($ch,[ref]$cp)|Out-Null
  $lp=[IntPtr](($cp.Y -shl 16) -bor ($cp.X -band 0xFFFF))
  [U32]::SendMessage($ch,0x0201,[IntPtr]1,$lp)|Out-Null
  Start-Sleep -Milliseconds 150
  [U32]::SendMessage($ch,0x0202,[IntPtr]0,$lp)|Out-Null
  Log "sent WM_LBUTTONDOWN/UP to client $($cp.X),$($cp.Y)"
}

Log "runner=$env:COMPUTERNAME os=$([System.Environment]::OSVersion.VersionString) admin=$isAdmin"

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
Front $h
Start-Sleep 2
Shot 'cdm-02-app'

# ---- 4. press All ----
$r=New-Object U32+RECT;[U32]::GetWindowRect($h,[ref]$r)|Out-Null
Log "window rect=$($r.Left),$($r.Top),$($r.Right),$($r.Bottom)"
$cdmdir=Split-Path $exe.FullName
Log "cdm dir: $((Get-ChildItem $cdmdir -Name -ErrorAction SilentlyContinue) -join ' , ')"
function CpuSec($pr){try{$pr.Refresh();return [math]::Round($pr.TotalProcessorTime.TotalSeconds,2)}catch{return -1}}
$cpu0=CpuSec $p
Log "cpu0=$cpu0"
$pre=HashCrop(($r.Left+120),($r.Top+120),560,420)
$ptb=New-Object U32+POINT; $ptb.X=$r.Left+47; $ptb.Y=$r.Top+78
$btn=[U32]::WindowFromPoint($ptb)
$cid=[U32]::GetDlgCtrlID($btn)
$sbb=New-Object System.Text.StringBuilder 256; [U32]::GetClassName($btn,$sbb,256)|Out-Null
Log "button hwnd=$btn class=$($sbb.ToString()) ctrlid=$cid"
$started=$false
try{Add-Type -AssemblyName Microsoft.VisualBasic;[Microsoft.VisualBasic.Interaction]::AppActivate($p.Id)|Out-Null;Log 'appactivated'}catch{Log "appactivate failed $($_.Exception.Message)"}
Start-Sleep 1

# attempt 1: UI Automation invoke on the button handle
try{
  $ae=[System.Windows.Automation.AutomationElement]::FromHandle($btn)
  $iv=$ae.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
  $iv.Invoke(); Log 'uia invoke sent'
}catch{Log "uia invoke failed $($_.Exception.Message)"}
Start-Sleep 6
$cpu=CpuSec $p
$ch=(HashCrop ($r.Left+120) ($r.Top+120) 560 420)
Log "after uia: changed=$($ch -ne $pre) cpu=$cpu"
if(($ch -ne $pre) -or ($cpu -gt $cpu0+0.3)){$started=$true}

# attempt 2: BM_CLICK
if(-not $started){
  [U32]::SendMessage($btn,0x00F5,[IntPtr]::Zero,[IntPtr]::Zero)|Out-Null; Log 'bm_click sent'
  Start-Sleep 6
  $cpu=CpuSec $p
  $ch=(HashCrop ($r.Left+120) ($r.Top+120) 560 420)
  Log "after bm_click: changed=$($ch -ne $pre) cpu=$cpu"
  if(($ch -ne $pre) -or ($cpu -gt $cpu0+0.3)){$started=$true}
}

# attempt 3: WM_COMMAND to the main window with the button id
if(-not $started){
  [U32]::SendMessage($h,0x0111,[IntPtr]$cid,$btn)|Out-Null; Log "wm_command sent id=$cid"
  Start-Sleep 6
  $cpu=CpuSec $p
  $ch=(HashCrop ($r.Left+120) ($r.Top+120) 560 420)
  Log "after wm_command: changed=$($ch -ne $pre) cpu=$cpu"
  if(($ch -ne $pre) -or ($cpu -gt $cpu0+0.3)){$started=$true}
}

# attempt 4: mouse messages to the main window in its client coordinates
if(-not $started){
  $cp=New-Object U32+POINT; $cp.X=$r.Left+47; $cp.Y=$r.Top+78
  [U32]::ScreenToClient($h,[ref]$cp)|Out-Null
  $lp=[IntPtr](($cp.Y -shl 16) -bor ($cp.X -band 0xFFFF))
  [U32]::SendMessage($h,0x0200,[IntPtr]0,$lp)|Out-Null
  [U32]::SendMessage($h,0x0201,[IntPtr]1,$lp)|Out-Null
  Start-Sleep -Milliseconds 120
  [U32]::SendMessage($h,0x0202,[IntPtr]0,$lp)|Out-Null
  Log "parent mouse messages sent at client $($cp.X),$($cp.Y)"
  Start-Sleep 6
  $cpu=CpuSec $p
  $ch=(HashCrop ($r.Left+120) ($r.Top+120) 560 420)
  Log "after parent mouse: changed=$($ch -ne $pre) cpu=$cpu"
  if(($ch -ne $pre) -or ($cpu -gt $cpu0+0.3)){$started=$true}
}
Log "started=$started"
Shot 'cdm-03-running'

# ---- 5. wait for the run to finish ----
$stable=0;$last=$pre;$elapsed=0;$cpuLast=(CpuSec $p)
while($elapsed -lt 1200){
  Start-Sleep 20;$elapsed+=20
  $cur=HashCrop(($r.Left+120),($r.Top+120),560,420)
  if($cur -ne $last){$stable=0}else{$stable++}
  $last=$cur
  $cpuNow=CpuSec $p
  $spd=@(Get-Process -Name 'diskspd*' -ErrorAction SilentlyContinue).Count
  if(($elapsed % 60) -eq 0){
    Log "t=$elapsed stable=$stable cpu=$cpuNow d=$([math]::Round($cpuNow-$cpuLast,2)) diskspd=$spd"
    Shot "cdm-run-$elapsed"
  }
  if($elapsed -ge 240 -and $stable -ge 6 -and ($cpuNow-$cpuLast) -lt 0.2 -and $spd -eq 0){Log "settled after ~$elapsed s";break}
  if($elapsed % 60 -eq 0){$cpuLast=$cpuNow}
}
Start-Sleep 5
Shot 'cdm-04-results'

# ---- 6. log text and combo values ----
try{
  $tc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Text)
  $texts=[System.Windows.Automation.AutomationElement]::FromHandle($h).FindAll([System.Windows.Automation.TreeScope]::Descendants,$tc)
  foreach($t in $texts){ if($t.Current.Name){Log "txt: $($t.Current.Name)"} }
}catch{Log "uia text error $($_.Exception.Message)"}
Log 'done'
