$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\filezilla-shots";New-Item -ItemType Directory -Force $out|Out-Null
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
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

# --- window-scoped UIA (the options-page Next RESPAWNS the installer; the old window stays as a hidden zombie and steals picks) ---
function Wins($like){$r=@();$kids=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $kids){try{if($e.Current.Name -like $like -and -not $e.Current.IsOffscreen){$r+=$e}}catch{}};return $r}
function PickIn($winLike,$name){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name -and -not $e.Current.IsOffscreen){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}}};return $false}
function SelIn($winLike,$name){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}}};return $false}
function SetValIn($winLike,$name,$val){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern).SetValue($val);return $true}}catch{}}};return $false}
function WaitIn($winLike,$name,$sec){$t=0;while($t -lt $sec){foreach($w in (Wins $winLike)){$all=$w.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name -and -not $e.Current.IsOffscreen){return $true}}catch{}}}};Start-Sleep 3;$t+=3};return $false}
function CountWins($like){return (Wins $like).Count}

# --- run the NSIS wizard (per-user install; scoped to visible windows) ---
$W='*FileZilla Client*Setup*'
if($ok){Start-Process $exe;Start-Sleep 18}
Mouse;Shot 'p1-license';Log 'p1'
$ok=PickIn $W 'I &Agree';Log "agree $ok";Start-Sleep 5;Mouse;Shot 'p2-options'
$ok=SelIn $W 'O&nly for me*';if(!$ok){$ok=SelIn $W '*nly for me*'};Log "peruser $ok";Start-Sleep 2;Mouse;Shot 'p2b-peruser'
$ok=PickIn $W '&Next >';Log "opt next $ok"
Start-Sleep 15;Log "setupwins $(CountWins '*Setup*')";Mouse;Shot 'p3-components'
$ok=PickIn $W '&Next >';Log "p4 next $ok";Start-Sleep 5;Mouse;Shot 'p4-location'
$ok=PickIn $W '&Next >';Log "p5 next $ok";Start-Sleep 5;Mouse;Shot 'p5-startmenu'
$ok=PickIn $W '&Install';if(!$ok){$ok=PickIn $W 'Install'};Log "install $ok"
Start-Sleep 8;Mouse;Shot 'p6-installing'
$w=WaitIn $W '&Finish' 150;if(!$w){$w=WaitIn $W 'Finish' 60};Log "finishbtn $w";Mouse;Shot 'p7-finish'
$ok=PickIn $W '&Finish';if(!$ok){$ok=PickIn $W 'Finish'};Log "done $ok";Start-Sleep 10
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force;Log 'notepad killed'

# --- launch FileZilla (finish-page Run checkbox; fallback to installed exe) ---
$A='FileZilla'
$fzw=WaitIn $A '*' 5
$fzwin=(CountWins 'FileZilla') -gt 0;Log "fzwin $fzwin"
if(!$fzwin){
  $fzexe=Get-ChildItem "$env:LOCALAPPDATA\Programs\FileZilla FTP Client","$env:ProgramFiles\FileZilla FTP Client","${env:ProgramFiles(x86)}\FileZilla FTP Client" -Filter filezilla.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if($fzexe){Log "launch $($fzexe.FullName)";Start-Process $fzexe.FullName;Start-Sleep 15;$fzwin=(CountWins 'FileZilla') -gt 0;Log "fzwin2 $fzwin"}
}
Start-Sleep 6
$null=PickIn $A '&OK';Start-Sleep 2
$null=PickIn $A '&No';Start-Sleep 2
Mouse;Shot 'a0-main';Log 'a0'
$r=SetValIn $A 'Host*' 'ftp.example.com';Log "host $r"
$r2=SetValIn $A 'Username*' 'demo';Log "user $r2"
Start-Sleep 2;Mouse;Shot 'a1-quickconnect';Log 'a1'
Keys '^s';Start-Sleep 5;Mouse;Shot 'a2-sitemanager';Log 'a2'
$null=PickIn '*Site Manager*' '&Close';if(!$null){$null=PickIn '*Site Manager*' 'Close'};Start-Sleep 2;Log 'sm closed'
$null=PickIn $A 'Edit';Start-Sleep 2
$null=PickIn $A 'Settings*';Start-Sleep 4;Log 'settings open'
Mouse;Shot 'a3-settings';Log 'a3'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
Log 'finished'
