$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\filezilla-shots";New-Item -ItemType Directory -Force $out|Out-Null
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function SetVal($name,$val){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern).SetValue($val);return $true}}catch{}};return $false}
function WaitFor($name,$sec){$t=0;while($t -lt $sec){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}};Start-Sleep 3;$t+=3};return $false}
function Keys($s){[System.Windows.Forms.SendKeys]::SendWait($s);Start-Sleep 2}

# --- get the plain official installer: repo copy first, then signed CDN URL ---
$exe="$PWD\FileZilla_3.72.1_win64-setup.exe"
$ok=$false
$expect='9af587dff5e09b80f10495b0c68b7a8bc8fb9748f1c9bd4b657e90622ec7fc49baa9590034ff290a0f027721553f8db7e0e16953adaf066f8966d1aeb0b59ccb'
function CheckExe(){
  if(!(Test-Path $exe)){return $false}
  $len=(Get-Item $exe).Length
  if($len -lt 1000000){Log "exe too small $len";return $false}
  $h=(Get-FileHash $exe -Algorithm SHA512).Hash.ToLower()
  Log "exe size=$len sha512=$h"
  if($h -eq $expect){Log 'sha512 OK';return $true}
  Log 'sha512 MISMATCH';return $false
}
$ok=CheckExe
if(!$ok){
  Remove-Item $exe -Force -ErrorAction SilentlyContinue
  $signed='https://dl4.cdn.filezilla-project.org/client/FileZilla_3.72.1_win64-setup.exe?h=KGCIgiu1S--JF6RfsDWbUw&x=1796227573'
  try{Invoke-WebRequest $signed -OutFile $exe -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36' -MaximumRedirection 5 -TimeoutSec 180;Log 'iwr signed done'}catch{Log "iwr signed fail $($_.Exception.Message)"}
  $ok=CheckExe
}
if(!$ok){Log 'FATAL no installer';exit 1}
$sh.MinimizeAll();Start-Sleep 2

# --- run the NSIS wizard ---
if($ok){Start-Process $exe;Start-Sleep 18}
Mouse;Shot 'p1-welcome';Log 'p1'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick '&Next') -or (Pick 'Next');Log "p2 next $ok";Start-Sleep 4;Mouse;Shot 'p2-license'
$ok=(Pick 'I &Agree') -or (Pick 'I Agree');Log "p3 agree $ok";Start-Sleep 4;Mouse;Shot 'p3-components'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick '&Next') -or (Pick 'Next');Log "p4 next $ok";Start-Sleep 4;Mouse;Shot 'p4-location'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick '&Next') -or (Pick 'Next');Log "p5 next $ok";Start-Sleep 4;Mouse;Shot 'p5-startmenu'
$ok=(Pick '&Install') -or (Pick 'Install');Log "install $ok"
Start-Sleep 10;Mouse;Shot 'p6-installing'
$w=WaitFor '&Finish' 120;if(!$w){$w=WaitFor 'Finish' 60};Log "finishbtn $w";Mouse;Shot 'p7-finish'
$ok=(Pick '&Finish') -or (Pick 'Finish');Log "done $ok";Start-Sleep 5
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force;Log 'notepad killed'

# --- launch FileZilla ---
$fzw=WaitFor '*FileZilla*' 40;Log "fzwin $fzw";Start-Sleep 4
# dismiss possible welcome/update dialogs
$null=(Pick '&No') -or (Pick 'No');Start-Sleep 2
$null=(Pick '&Close') -or (Pick 'Close');Start-Sleep 2
$sh.MinimizeAll()
Start-Process 'C:\Program Files\FileZilla FTP Client\filezilla.exe' -ErrorAction SilentlyContinue
Start-Sleep 12;Mouse;Shot 'a0-main';Log 'a0'
# quickconnect host
$r=SetVal 'Host*' 'ftp.example.com';if(!$r){$r=SetVal '*Host*' 'ftp.example.com'};Log "host $r"
$r2=SetVal 'Username*' 'demo';if(!$r2){$r2=SetVal '*Username*' 'demo'};Log "user $r2"
Start-Sleep 2;Mouse;Shot 'a1-quickconnect';Log 'a1'
# site manager via Ctrl+S
Keys '^s';Start-Sleep 5;Mouse;Shot 'a2-sitemanager';Log 'a2'
$null=(Pick '&Close') -or (Pick 'Close') -or (Pick 'Cancel');Start-Sleep 2;Log 'sm closed'
# settings dialog via Ctrl+P? use Edit > Settings = Ctrl+P in FileZilla is 'Settings'? (actually Edit->Settings). try UIA menu
Keys '^p';Start-Sleep 5;Mouse;Shot 'a3-settings';Log 'a3'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
