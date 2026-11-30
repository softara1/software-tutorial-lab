$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\ev-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'tog'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle()}elseif($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://www.voidtools.com/Everything-1.4.1.1032.x64-Setup.exe'
try{Invoke-WebRequest $url -OutFile "$PWD\ev-setup.exe" -UseBasicParsing}catch{Log ('dl fail '+$_)}
Log ('size '+(Get-Item "$PWD\ev-setup.exe").Length)
$m=Start-Process "$PWD\ev-setup.exe" -ArgumentList '/S' -PassThru
if(!$m.WaitForExit(90000)){Log 'install timeout';Get-Process|Where-Object{$_.ProcessName -like 'ev-setup*'}|Stop-Process -Force -ErrorAction SilentlyContinue}else{Log "install exit $($m.ExitCode)"}
$exe='C:\Program Files\Everything\Everything.exe'
Log ('exe '+(Test-Path $exe)+' run3')
if(!(Test-Path $exe)){Log 'no exe'}
$d="$env:USERPROFILE\Documents";New-Item -ItemType Directory -Force "$d\Projects" | Out-Null
'a'|Set-Content "$d\Projects\report-2026.txt";'b'|Set-Content "$d\Projects\invoice-march.txt";'c'|Set-Content "$d\Projects\photo-list.txt";'d'|Set-Content "$d\notes.txt"
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe;Start-Sleep 150;Mouse;Shot 'a09-start';Dump 'a09-start'
$wsh.AppActivate('Everything')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 4;Mouse;Shot 'a10-max';Dump 'a10-max'
function Key($k,$name,$wait){$wsh.AppActivate('Everything')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
Key 'report' 'a11-search' 4
Key '^a' 'a11b-clear' 1
Key '*.txt' 'a12-txt' 4
Key '%f' 'a13-file-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%e' 'a14-edit-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%v' 'a15-view-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%s' 'a16-search-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' 'a17-tools-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^p' 'a18-options' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^+n' 'a19-advanced' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Get-Process | Where-Object {$_.ProcessName -like 'Everything*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
