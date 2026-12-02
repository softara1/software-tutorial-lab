$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\cpuz-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}

$url='https://download.cpuid.com/cpu-z/cpu-z_3.02-en.exe'
Invoke-WebRequest $url -OutFile "$PWD\cpuz-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\cpuz-setup.exe").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\cpuz-setup.exe" -PassThru;Start-Sleep 12;Mouse;Shot 'z0-welcome';Dump 'z0-welcome'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick 'Next*');Log "next1 $ok";Start-Sleep 4;Mouse;Shot 'z1-license';Dump 'z1-license'
$r=(Sel 'I accept the agreement');if(!$r){$r=Sel 'I &accept the agreement'};Log "accept $r";Start-Sleep 2;Mouse;Shot 'z2-accepted';Dump 'z2-accepted'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick 'Next*');Log "next2 $ok";Start-Sleep 4;Mouse;Shot 'z3-dest';Dump 'z3-dest'
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick 'Next*');Log "next3 $ok";Start-Sleep 3
$ok=(Pick '&Next >') -or (Pick 'Next >') -or (Pick 'Next*');Log "next4 $ok";Start-Sleep 3;Mouse;Shot 'z4-ready';Dump 'z4-ready'
$ok=(Pick '&Install') -or (Pick 'Install') -or (Pick 'Install*');Log "install $ok";Start-Sleep 10;Mouse;Shot 'z5-installing';Dump 'z5-installing'
Start-Sleep 25;Mouse;Shot 'z6-finish';Dump 'z6-finish'
$ok=(Pick '&Finish') -or (Pick 'Finish') -or (Pick 'Finish*');Log "finish $ok";Start-Sleep 5
Get-Process cpuz* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 2
Get-Process | ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
$exe=(Get-ChildItem 'C:\Program Files\CPUID\CPU-Z','C:\Program Files (x86)\CPUID\CPU-Z' -Recurse -Filter 'cpuz.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe $exe"
if(!$exe){Log 'no exe, silent install';$m=Start-Process "$PWD\cpuz-setup.exe" -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -PassThru;if(!$m.WaitForExit(240000)){Log 'silent timeout'}else{Log "silent exit $($m.ExitCode)"};$exe=(Get-ChildItem 'C:\Program Files\CPUID\CPU-Z','C:\Program Files (x86)\CPUID\CPU-Z' -Recurse -Filter 'cpuz.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe2 $exe"}
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe;Start-Sleep 20;Mouse;Shot 'a0-cpu';Dump 'a0-cpu'
foreach($t in @(@('Mainboard','a1-mainboard'),@('Memory','a2-memory'),@('SPD','a3-spd'),@('Graphics','a4-graphics'),@('Bench','a5-bench'))){
  $wsh.AppActivate('CPU-Z')|Out-Null;Start-Sleep 1
  $r=Sel $t[0];Log "$($t[1]) sel $r";Start-Sleep 4;Mouse;Shot $t[1];Dump $t[1]
}
$wsh.AppActivate('CPU-Z')|Out-Null;Start-Sleep 1
$ok=(Pick 'Bench CPU') -or (Pick 'Bench*');Log "bench $ok";Start-Sleep 30;Mouse;Shot 'a6-benchrun';Dump 'a6-benchrun'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
