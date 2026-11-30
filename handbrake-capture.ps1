$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\hb-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'tog'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle()}elseif($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://github.com/HandBrake/HandBrake/releases/download/1.11.2/HandBrake-1.11.2-x86_64-Win_GUI.exe'
try{Invoke-WebRequest $url -OutFile "$PWD\hb-setup.exe" -UseBasicParsing}catch{Log ('dl fail '+$_)}
Log ('size '+(Get-Item "$PWD\hb-setup.exe").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\hb-setup.exe" -PassThru;Start-Sleep 12;Mouse;Shot 'w0-first';Dump 'w0-first'
for($i=1;$i -le 6;$i++){ $ok=(Pick 'I Agree' 'inv') -or (Pick 'Next >' 'inv') -or (Pick 'Install' 'inv'); if(!$ok){$wsh.SendKeys('{ENTER}')}; Start-Sleep 5;Mouse;Shot "w$($i+1)-page";Dump "w$($i+1)-page" }
Get-Process | Where-Object {$_.ProcessName -like 'hb-setup*' -or $_.ProcessName -like 'HandBrake*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process "$PWD\hb-setup.exe" -ArgumentList '/S' -PassThru
if(!$m.WaitForExit(240000)){Log 'install timeout';Get-Process|Where-Object{$_.ProcessName -like 'hb-setup*'}|Stop-Process -Force -ErrorAction SilentlyContinue}else{Log "install exit $($m.ExitCode)"}
$exe=(Get-ChildItem 'C:\Program Files\HandBrake' -Recurse -Filter 'HandBrake.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
Log ('exe '+$exe)
$v="$env:USERPROFILE\Videos";New-Item -ItemType Directory -Force $v|Out-Null
foreach($u in 'https://raw.githubusercontent.com/mediaelement/mediaelement-files/master/big_buck_bunny.mp4','https://download.samplelib.com/mp4/sample-10s.mp4'){try{Invoke-WebRequest $u -OutFile "$v\sample.mp4" -UseBasicParsing;if((Get-Item "$v\sample.mp4").Length -gt 100000){break}}catch{Log ('vid fail '+$u)}}
Log ('video '+(Get-Item "$v\sample.mp4").Length)
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe -ArgumentList "`"$v\sample.mp4`"";Start-Sleep 40;Mouse;Shot 'a09-start'
$wsh.AppActivate('HandBrake')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 5;Mouse;Shot 'a10-max'
function Key($k,$name,$wait){$wsh.AppActivate('HandBrake')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name}
Key '%f' 'a13-file-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' 'a14-tools-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%q' 'a15-queue-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%p' 'a16-presets-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%h' 'a17-help-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' 'a18-tools2' 1
$wsh.SendKeys('{ENTER}');Start-Sleep 4;Mouse;Shot 'a19-options'
$wsh.SendKeys('{ESC}');Start-Sleep 2
Get-Process | Where-Object {$_.ProcessName -like 'HandBrake*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
