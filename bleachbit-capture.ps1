$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\bleachbit-shots";New-Item -ItemType Directory -Force $out|Out-Null
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Keys($s){[System.Windows.Forms.SendKeys]::SendWait($s);Start-Sleep 2}
$exe="$PWD\BleachBit-6.0.6-setup.exe"
$ok=$false
$expect='a8d27535cdc53e89c21090eabca6026d32c4d385863f8dfc6fc8814bda7881c4'
function CheckExe(){
  if(!(Test-Path $exe)){return $false}
  $len=(Get-Item $exe).Length
  if($len -lt 1000000){Log "exe too small $len";return $false}
  $h=(Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
  Log "exe size=$len sha256=$h"
  if($h -eq $expect){Log 'sha256 OK';return $true}
  Log 'sha256 MISMATCH';return $false
}
$ok=CheckExe
if(!$ok){
  Remove-Item $exe -Force -ErrorAction SilentlyContinue
  $url='https://download.bleachbit.org/BleachBit-6.0.6-setup.exe'
  try{Invoke-WebRequest $url -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 300;Log 'iwr done'}catch{Log "iwr fail $($_.Exception.Message)"}
  $ok=CheckExe
}
if(!$ok){Log 'FATAL no installer';exit 1}
$sh.MinimizeAll();Start-Sleep 2
function Wins($like){$r=@();$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if($e.Current.Name -like $like -and -not $e.Current.IsOffscreen){$r+=$e}}catch{}};return $r}
function PickIn($winLike,$name){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}}};return $false}
function WaitIn($winLike,$name,$sec){$t=0;while($t -lt $sec){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}}};Start-Sleep 3;$t+=3};return $false}
function CountWins($like){return (Wins $like).Count}
function FocusWin($like){$ws=Wins $like; if($ws.Count -gt 0){try{$ws[0].SetFocus();return $true}catch{}};return $false}
function DumpWins($tag){$names=@();$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if(-not $e.Current.IsOffscreen){$names+=$e.Current.Name}}catch{}};Log "$tag wins: $($names -join ' | ')"}
$W='*BleachBit*Setup*'
Start-Process $exe
$t=0;while($t -lt 60){if((CountWins $W) -ge 1){break};Start-Sleep 3;$t+=3}
Start-Sleep 4
DumpWins 'after-launch'
$null=FocusWin 'Installer Language';if((CountWins 'Installer Language') -ge 1){Mouse;Shot 'p0-language';Keys '{ENTER}';Log 'language EN ok';Start-Sleep 5}
$null=FocusWin $W;Mouse;Shot 'p1-welcome';Log 'p1'
Keys '%n';Log 'welcome next sent';Start-Sleep 5;$null=FocusWin $W;Mouse;Shot 'p2-license'
Keys '%a';Log 'agree sent';Start-Sleep 5;$null=FocusWin $W;Mouse;Shot 'p3-components'
Keys '%n';Log 'comp next sent';Start-Sleep 5;$null=FocusWin $W;Mouse;Shot 'p4-location'
Keys '%n';Log 'loc next sent';Start-Sleep 5;$null=FocusWin $W;Mouse;Shot 'p5-startmenu'
Keys '%i';Log 'install sent';Start-Sleep 8;Mouse;Shot 'p6-installing'
$w=WaitIn $W '&Finish' 150;if(!$w){$w=WaitIn $W 'Finish' 60};Log "finishbtn $w";$null=FocusWin $W;Mouse;Shot 'p7-finish'
Keys '%f';Log 'finish sent';Start-Sleep 15
$A='BleachBit'
$bbwin=$false;$t=0;while($t -lt 90){if((CountWins $A) -ge 1){$bbwin=$true;break};Start-Sleep 3;$t+=3};Log "bbwin $bbwin"
if(!$bbwin){
  $bbexe=Get-ChildItem "$env:ProgramFiles\BleachBit","${env:ProgramFiles(x86)}\BleachBit","$env:LOCALAPPDATA\Programs\BleachBit" -Filter bleachbit.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if($bbexe){Log "launch $($bbexe.FullName)";Start-Process $bbexe.FullName;$t=0;while($t -lt 90){if((CountWins $A) -ge 1){$bbwin=$true;break};Start-Sleep 3;$t+=3};Log "bbwin2 $bbwin"}
}
DumpWins 'after-app'
Start-Sleep 6;$null=FocusWin $A
Mouse;Shot 'a0-main';Log 'a0'
$tgl=$false;$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.ControlType -eq [Windows.Automation.ControlType]::CheckBox -and $e.Current.Name -like 'Temporary*'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();$tgl=$true;break}}catch{}};Log "toggle temp $tgl"
Start-Sleep 2;Mouse;Shot 'a1-checked';Log 'a1'
$pr=$false;$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq 'Preferences'){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();$pr=$true;break}}catch{}};Log "prefs $pr"
Start-Sleep 5;Mouse;Shot 'a2-prefs';Log 'a2'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
