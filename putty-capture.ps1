$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\putty-shots";New-Item -ItemType Directory -Force $out|Out-Null
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}
function SetVal($name,$val){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern).SetValue($val);return $true}}catch{}};return $false}
function WaitFor($name,$sec){$t=0;while($t -lt $sec){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){return $true}}catch{}};Start-Sleep 3;$t+=3};return $false}

$url='https://the.earth.li/~sgtatham/putty/0.85/w64/putty-64bit-0.85-installer.msi'
Invoke-WebRequest $url -OutFile "$PWD\putty-setup.msi" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\putty-setup.msi").Length)
$sh.MinimizeAll();Start-Sleep 2;Start-Process 'msiexec.exe' -ArgumentList '/i',"`"$PWD\putty-setup.msi`"";Start-Sleep 15;Mouse;Shot 'p1-welcome';Log 'p1'
foreach($n in 'p2-dest','p3-features','p4-ready'){
  $ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick '&Next') -or (Pick 'Next');Log "$n next $ok";Start-Sleep 3;Mouse;Shot $n
}
$ok=(Pick '&Install') -or (Pick 'Install');Log "install $ok"
Start-Sleep 10;Mouse;Shot 'p5-installing'
$w=WaitFor '&Finish' 120;Log "finishbtn $w";Mouse;Shot 'p6-finish'
$ok=(Pick '&Finish') -or (Pick 'Finish');Log "done $ok";Start-Sleep 4
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force;Start-Sleep 3;Log 'notepad killed'
# launch PuTTY
Start-Process 'C:\Program Files\PuTTY\putty.exe';Start-Sleep 8;Mouse;Shot 'a0-session';Log 'a0'
$r=SetVal 'Host Name*' 'ssh.example.com';Log "host $r";Start-Sleep 2;Mouse;Shot 'a1-host'
$r=SetVal 'Saved Sessions' 'myserver';if(!$r){$r=SetVal '*Saved*' 'myserver'};Log "savedname $r";Start-Sleep 2
$ok=(Pick '&Save') -or (Pick 'Save');Log "save $ok";Start-Sleep 3;Mouse;Shot 'a2-saved'
$r=Sel 'Translation';Log "trans $r";Start-Sleep 3;Mouse;Shot 'a3-translation'
# puttygen
Start-Process 'C:\Program Files\PuTTY\puttygen.exe';Start-Sleep 8
$ok=(Pick '&Generate') -or (Pick 'Generate');Log "gen $ok"
for($i=0;$i -lt 40;$i++){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point((500+($i*17)%400),(300+($i*29)%200));Start-Sleep -Milliseconds 250}
Mouse;Shot 'a4-puttygen';Log 'a4'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
