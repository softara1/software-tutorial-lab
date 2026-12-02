$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class U32{[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);}
"@
$out="$PWD\bleachbit-shots";New-Item -ItemType Directory -Force $out|Out-Null;Remove-Item "$out\*" -Force -ErrorAction SilentlyContinue
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function ClickAt($x,$y){[U32]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400;[U32]::mouse_event(2,0,0,0,0);Start-Sleep -Milliseconds 150;[U32]::mouse_event(4,0,0,0,0);Start-Sleep 2}
function HashCrop($x,$y,$w,$h){try{$b=New-Object Drawing.Bitmap $w,$h;$g=[Drawing.Graphics]::FromImage($b);$g.CopyFromScreen($x,$y,0,0,(New-Object Drawing.Size($w,$h)));$ms=New-Object IO.MemoryStream;$b.Save($ms,[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$b.Dispose();return [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash($ms.ToArray()))}catch{return 'err'}}
$exe="$PWD\BleachBit-6.0.6-setup.exe"
$expect='a8d27535cdc53e89c21090eabca6026d32c4d385863f8dfc6fc8814bda7881c4'
function CheckExe(){if(!(Test-Path $exe)){return $false};$len=(Get-Item $exe).Length;if($len -lt 1000000){Log "exe too small $len";return $false};$h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower();Log "exe size=$len sha256=$h";if($h -eq $expect){Log 'sha256 OK';return $true};Log 'sha256 MISMATCH';return $false}
$ok=CheckExe
if(!$ok){
  Remove-Item $exe -Force -ErrorAction SilentlyContinue
  $url='https://download.bleachbit.org/BleachBit-6.0.6-setup.exe'
  try{Invoke-WebRequest $url -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 300;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)"}
  $ok=CheckExe
}
if(!$ok){Log 'FATAL no installer';exit 1}
$sh.MinimizeAll();Start-Sleep 2
function Wins($like){$r=@();$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if($e.Current.Name -like $like -and -not $e.Current.IsOffscreen){$r+=$e}}catch{}};return ,$r}
function WaitIn($winLike,$name,$sec){$t=0;while($t -lt $sec){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}}};Start-Sleep 3;$t+=3};return $false}
function CountWins($like){return (Wins $like).Count}
function FocusWin($like){$ws=Wins $like; if($ws.Count -gt 0){try{$ws[0].SetFocus();return $true}catch{}};return $false}
function WinRect($like){$ws=Wins $like;if($ws.Count -gt 0){try{return $ws[0].Current.BoundingRectangle}catch{}};return $null}
function DumpWins($tag){$names=@();$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if(-not $e.Current.IsOffscreen){$names+=$e.Current.Name}}catch{}};Log "$tag wins: $($names -join ' | ')"}
$W='*BleachBit*Setup*'
Start-Process $exe
$t=0;while($t -lt 60){if((CountWins $W) -ge 1 -or (CountWins 'Installer Language') -ge 1){break};Start-Sleep 3;$t+=3}
Start-Sleep 4
DumpWins 'after-launch'
if((CountWins 'Installer Language') -ge 1){
  Mouse;Shot 'p0-language'
  for($k=0;$k -lt 3 -and (CountWins 'Installer Language') -ge 1;$k++){
    $okI=$false
    foreach($w in (Wins 'Installer Language')){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq 'OK' -and $e.Current.ControlType -eq [Windows.Automation.ControlType]::Button){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$okI=$true;break}}catch{}};if($okI){break}}
    Log "lang invoke ok=$okI k=$k"
    if(!$okI){$null=FocusWin 'Installer Language';[System.Windows.Forms.SendKeys]::SendWait('{ENTER}')}
    Start-Sleep 3
  }
  Log "language closed=$((CountWins 'Installer Language') -lt 1)"
  $t=0;while($t -lt 300){if((CountWins $W) -ge 1){break};if(($t % 30) -eq 0){Log "waiting setup t=$t"};Start-Sleep 3;$t+=3}
  Log "setup present=$((CountWins $W) -ge 1) t=$t";Start-Sleep 4
}
$t=0;while($t -lt 300){if((CountWins $W) -ge 1){break};if(($t % 30) -eq 0){Log "waiting setup2 t=$t"};Start-Sleep 3;$t+=3}
if((CountWins $W) -lt 1){Log 'FATAL setup window never appeared';DumpWins 'fatal'}else{Log "setup ready t=$t"}
$names=@('p1','p2','p3','p4','p5','p6','p7','p8')
$advancedPages=0
for($i=0;$i -lt 8;$i++){
  if((CountWins $W) -lt 1){Log "setup gone at i=$i";break}
  $null=FocusWin $W
  $r=WinRect $W;if(!$r){Log "no rect i=$i";Start-Sleep 3;continue}
  Mouse;Shot $names[$i];Log "shot $($names[$i])"
  $cx=[int]($r.Right-141);$cy=[int]($r.Bottom-23)
  if((WaitIn $W '*Finish*' 2)){
    ClickAt $cx $cy;Log "finish clicked i=$i";Start-Sleep 10;break
  }
  $hx=[int]($r.Left+155);$hy=[int]($r.Top+40)
  $h0=HashCrop $hx $hy 300 200
  $adv=$false
  for($k=0;$k -lt 3;$k++){
    ClickAt $cx $cy;Start-Sleep 3
    if((CountWins $W) -lt 1){$adv=$true;break}
    $h1=HashCrop $hx $hy 300 200
    if($h1 -ne $h0){$adv=$true;break}
    Log "click no-effect i=$i k=$k"
  }
  if($adv){$advancedPages++;Log "advanced i=$i";continue}
  Log "no-advance i=$i waiting-for-finish"
  $wf=WaitIn $W '*Finish*' 300;Log "finishbtn $wf"
  $null=FocusWin $W;Mouse;Shot 'p9-finish'
  $r=WinRect $W;if($r){ClickAt ([int]($r.Right-141)) ([int]($r.Bottom-23));Log 'finish clicked2';Start-Sleep 10}
  break
}
Log "advancedPages=$advancedPages setupWins=$((CountWins $W))"
$A='BleachBit'
$bbwin=$false;$t=0;while($t -lt 90){if((CountWins $A) -ge 1){$bbwin=$true;break};Start-Sleep 3;$t+=3};Log "bbwin $bbwin"
if(!$bbwin){
  $bbexe=Get-ChildItem "$env:ProgramFiles\BleachBit","${env:ProgramFiles(x86)}\BleachBit","$env:LOCALAPPDATA\Programs\BleachBit" -Filter bleachbit.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if($bbexe){Log "launch $($bbexe.FullName)";Start-Process $bbexe.FullName;$t=0;while($t -lt 90){if((CountWins $A) -ge 1){$bbwin=$true;break};Start-Sleep 3;$t+=3};Log "bbwin2 $bbwin"}
}
DumpWins 'after-app'
if($bbwin){
  Start-Sleep 6;$null=FocusWin $A
  Mouse;Shot 'a0-main';Log 'a0'
  $tgl=$false
  foreach($w in (Wins $A)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like 'Temporary*'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();$tgl=$true;break}}catch{}};if($tgl){break}}
  Log "toggle temp $tgl"
  if(!$tgl){$r=WinRect $A;if($r){ClickAt ([int]($r.Left+45)) ([int]($r.Top+170));Log 'toggle fallback click'}}
  Start-Sleep 2;Mouse;Shot 'a1-checked';Log 'a1'
  $cl=$false
  foreach($w in (Wins $A)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -eq 'Clean'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$cl=$true;break}}catch{}};if($cl){break}}
  Log "clean btn $cl"
  if(!$cl){$r=WinRect $A;if($r){ClickAt ([int]($r.Left+110)) ([int]($r.Top+45));Log 'clean fallback click'}}
  Start-Sleep 6;Mouse;Shot 'a2-confirm';Log 'a2'
  $del=$false;$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if($e.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and $e.Current.Name -eq 'Delete'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$del=$true;break}}catch{}}
  Log "delete btn $del"
  Start-Sleep 25;Mouse;Shot 'a3-done';Log 'a3'
}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
