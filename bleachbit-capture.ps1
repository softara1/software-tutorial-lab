$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{
 [DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);
 [DllImport("user32.dll")]public static extern System.IntPtr GetForegroundWindow();
 [DllImport("user32.dll")]public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(System.IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(System.IntPtr h, int c);
 public struct RECT{public int Left;public int Top;public int Right;public int Bottom;}
}
"@
$out="$PWD\bleachbit-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function ProcWin($titlePat){$p=Get-Process -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle -like $titlePat} | Select-Object -First 1;if($p){return $p.MainWindowHandle};return [IntPtr]::Zero}
function RectOf($h){$r=New-Object U32+RECT;$null=[U32]::GetWindowRect($h,[ref]$r);return $r}
function Front($h){$null=[U32]::ShowWindow($h,9);$null=[U32]::SetForegroundWindow($h);Start-Sleep 1}
function UiaInvoke($hwnd,$ctype,$namePat){
  try{$root=[Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){if($e.Current.ControlType -eq $ctype -and $e.Current.Name -like $namePat){
      $p=$null
      if($e.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern,[ref]$p)){$p.Invoke();return $true}
    }}
  }catch{Log "uia err $namePat $($_.Exception.Message)"}
  return $false}
function UiaToggle($hwnd,$namePat){
  try{$root=[Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like $namePat){
      $p=$null
      if($e.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern,[ref]$p)){$p.Toggle();return $true}
    }}
  }catch{Log "uia tgl err"}
  return $false}
function UiaSelect($hwnd,$namePat){
  try{$root=[Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){if($e.Current.Name -like $namePat){
      $p=$null
      if($e.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern,[ref]$p)){$p.Select();return $true}
    }}
  }catch{Log "uia sel err"}
  return $false}
function UiaNames($hwnd){try{$root=[Windows.Automation.AutomationElement]::FromHandle($hwnd);$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$i=0;foreach($e in $all){if($e.Current.Name -and $i -lt 60){Log "uia: $($e.Current.ControlType.ProgrammaticName) :: $($e.Current.Name)";$i++}}}catch{Log 'uia dump err'}}

# --- get BleachBit: portable zip first (no installer/UAC issues), installer fallback ---
$bbinst=$null
$zip="$PWD\BleachBit-6.0.6-portable.zip"
if(!(Test-Path $zip)){try{Invoke-WebRequest 'https://download.bleachbit.org/BleachBit-6.0.6-portable.zip' -OutFile $zip -UseBasicParsing -UserAgent 'Mozilla/5.0' -MaximumRedirection 5 -TimeoutSec 300;Log 'zip download done'}catch{Log "zip dl fail $($_.Exception.Message)"}}
if(Test-Path $zip){
  $zh=(Get-FileHash $zip -Algorithm SHA256).Hash.ToLower();Log "zip sha256=$zh"
  $dst="$PWD\bb-portable"
  try{Expand-Archive $zip -DestinationPath $dst -Force;Log 'expand done'}catch{Log "expand fail $($_.Exception.Message)"}
  $f=Get-ChildItem $dst -Recurse -Filter bleachbit.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if($f){$bbinst=$f.FullName}
}
if(!$bbinst){
  Log 'portable failed; trying silent installer'
  $exe="$PWD\BleachBit-6.0.6-setup.exe"
  if(Test-Path $exe){
    $h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "sha256=$h"
    $p=Start-Process $exe -ArgumentList '/S' -PassThru
    try{Wait-Process -Id $p.Id -Timeout 90 -ErrorAction Stop}catch{Log 'launcher wait timeout'}
    for($i=0;$i -lt 75 -and !$bbinst;$i++){
      Start-Sleep 2
      foreach($c in @("${env:ProgramFiles(x86)}\BleachBit\bleachbit.exe","${env:ProgramFiles}\BleachBit\bleachbit.exe","$env:LOCALAPPDATA\BleachBit\bleachbit.exe")){if(Test-Path $c){$bbinst=$c;break}}
    }
  }
}
Log "bbinst=$bbinst"
if(!$bbinst){Log 'FATAL bleachbit.exe not found';exit 1}
Log "bbinst=$bbinst"

# --- launch app ---
$sh.MinimizeAll();Start-Sleep 2
Start-Process $bbinst
$A=$false;$bh=[IntPtr]::Zero;$t=0
while($t -lt 180){$p=Get-Process bleachbit -ErrorAction SilentlyContinue | Select-Object -First 1;if($p -and $p.MainWindowHandle -ne [IntPtr]::Zero){$bh=$p.MainWindowHandle;$A=$true;break};Start-Sleep 3;$t+=3}
Log "bbwin $A t=$t"
if(!$A){Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win: $($_.ProcessName) :: $($_.MainWindowTitle)"};exit 1}
Start-Sleep 10
# dismiss any first-run/update dialogs
for($k=0;$k -lt 3;$k++){
  $d=ProcWin '*BleachBit*'
  $esc=[Windows.Automation.SendKeys]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}');Start-Sleep 2
}
Front $bh;Start-Sleep 2

# maximize for a clean full window
$r0=RectOf $bh
$null=[U32]::ShowWindow($bh,3);Start-Sleep 2;Front $bh
Mouse;Shot 'a0-main';Log 'a0-main'
UiaNames $bh

# --- a1: tick a couple of safe items (Temporary files + Recycle bin) then PREVIEW ---
$t1=UiaToggle $bh 'Temporary*';Log "tgl temp $t1"
$t2=UiaToggle $bh 'Recycle*';Log "tgl recycle $t2"
Start-Sleep 2;Mouse;Shot 'a1-checked';Log 'a1-checked'
$pv=UiaInvoke $bh ([Windows.Automation.ControlType]::Button) 'Preview'
Log "preview btn $pv"
if(!$pv){$r=RectOf $bh;ClickAt ([int]($r.Left+60)) ([int]($r.Top+40));Log 'preview fallback click'}
# wait for scan to finish: poll until status text mentions 'Done' or timeout 240s
$t=0;$done=$false
while($t -lt 240){
  try{$root=[Windows.Automation.AutomationElement]::FromHandle($bh)
    $all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Text -and ($e.Current.Name -like 'Done*' -or $e.Current.Name -like '*Disk space*')){$done=$true;break}}
  }catch{}
  if($done){break}
  Start-Sleep 5;$t+=5
}
Log "preview done=$done t=$t"
Start-Sleep 3;Front $bh;Mouse;Shot 'a2-preview';Log 'a2-preview'

# --- a3: Preferences (General tab) ---
$mn=UiaInvoke $bh ([Windows.Automation.ControlType]::Button) 'Menu'
if(!$mn){$mn=UiaInvoke $bh ([Windows.Automation.ControlType]::Button) '*menu*'}
Log "menu btn $mn"
if(!$mn){$r=RectOf $bh;ClickAt ([int]($r.Left+18)) ([int]($r.Top+18));Log 'menu fallback click (top-left)'}
Start-Sleep 2;Mouse;Shot 'a3-menu';Log 'a3-menu'
$pf=$false
try{$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
  foreach($e in $kids){if($e.Current.ControlType -eq [Windows.Automation.ControlType]::MenuItem -and $e.Current.Name -like 'Preferences*'){
    $p=$null;if($e.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern,[ref]$p)){$p.Invoke();$pf=$true;break}
    $p2=$null;if(!$pf -and $e.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern,[ref]$p2)){$p2.Select();$pf=$true;break}
  }}}catch{Log "pref mi err"}
Log "pref menuitem $pf"
if(!$pf){[System.Windows.Forms.SendKeys]::SendWait('{DOWN}');Start-Sleep 1;[System.Windows.Forms.SendKeys]::SendWait('{ENTER}');Log 'pref fallback keys'}
Start-Sleep 5
$ph=ProcWin '*Preferences*'
Log "pref win=$ph"
if($ph -eq [IntPtr]::Zero){Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object {Log "win4: $($_.ProcessName) :: $($_.MainWindowTitle)"}}
if($ph -ne [IntPtr]::Zero){
  Front $ph;Mouse;Shot 'a4-prefs';Log 'a4-prefs'
  # --- a5: Cookies tab ---
  $ck=UiaSelect $ph 'Cookies*'
  if(!$ck){$ck=UiaInvoke $ph ([Windows.Automation.ControlType]::TabItem) 'Cookies*'}
  Log "cookies tab $ck"
  if(!$ck){$rp=RectOf $ph;ClickAt ([int]($rp.Left+70)) ([int]($rp.Top+180));Log 'cookies fallback click'}
  Start-Sleep 4;Mouse;Shot 'a5-cookies';Log 'a5-cookies'
  # close prefs
  UiaInvoke $ph ([Windows.Automation.ControlType]::Button) 'Close' | Out-Null
  Start-Sleep 2
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
