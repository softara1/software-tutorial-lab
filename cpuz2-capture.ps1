$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\cpuz-shots2";New-Item -ItemType Directory -Force $out|Out-Null
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}
function WaitFor($name,$sec){$t=0;while($t -lt $sec){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}};Start-Sleep 3;$t+=3};return $false}

$url='https://download.cpuid.com/cpu-z/cpu-z_3.02-en.exe'
Invoke-WebRequest $url -OutFile "$PWD\cpuz-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\cpuz-setup.exe").Length)
$sh.MinimizeAll();Start-Sleep 2;Start-Process "$PWD\cpuz-setup.exe";Start-Sleep 12;Mouse;Shot 'z0-first';Log 'z0'
$r=(Sel 'I accept the agreement');if(!$r){$r=Sel 'I &accept the agreement'};Log "accept $r";Start-Sleep 2;Mouse;Shot 'z1-accepted'
$names='z2-p2','z3-p3','z4-p4','z5-p5'
foreach($n in $names){
  $ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick '&Next') -or (Pick 'Next');Log "$n next $ok";Start-Sleep 3;Mouse;Shot $n
}
$ok=(Pick '&Install') -or (Pick 'Install');Log "install $ok"
Start-Sleep 8;Mouse;Shot 'z6-installing'
$w=WaitFor '&Finish' 90;Log "finishbtn $w";Mouse;Shot 'z7-finish'
$ok=(Pick '&Finish') -or (Pick 'Finish');Log "done $ok";Start-Sleep 3
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
