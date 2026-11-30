$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\aud-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://github.com/audacity/audacity/releases/download/Audacity-4.0.2/audacity-win-4.0.2-x86_64.msi'
try{Invoke-WebRequest $url -OutFile "$PWD\aud-setup.msi" -UseBasicParsing}catch{Log ('dl fail '+$_)}
Log ('size '+(Get-Item "$PWD\aud-setup.msi").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process msiexec -ArgumentList "/i `"$PWD\aud-setup.msi`"" -PassThru;Start-Sleep 20;Mouse;Shot 'w0-first';Dump 'w0-first'
for($i=1;$i -le 7;$i++){ $ok=(Pick 'Next >' 'inv') -or (Pick 'Next' 'inv') -or (Pick 'I Agree' 'inv'); if(!$ok){$wsh.SendKeys('{ENTER}')}; Start-Sleep 3;Mouse;Shot "w$i-page";Dump "w$i-page" }
Get-Process | Where-Object {$_.ProcessName -like 'msiexec*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process msiexec -ArgumentList "/i `"$PWD\aud-setup.msi`" /qn" -PassThru
if(!$m.WaitForExit(600000)){Log 'install timeout'}else{Log "install exit $($m.ExitCode)"}
$exe=(Get-ChildItem 'C:\Program Files' -Recurse -Filter 'Audacity*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
Log ('exe '+$exe)
Add-Type -AssemblyName System.Speech
$d="$env:USERPROFILE\Music";New-Item -ItemType Directory -Force $d|Out-Null
$sp=New-Object System.Speech.Synthesis.SpeechSynthesizer;$sp.SetOutputToWaveFile("$d\sample.wav");$sp.Speak('Hello, this is a sample recording for the Audacity tutorial.');$sp.Dispose()
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe -ArgumentList "`"$d\sample.wav`"";Start-Sleep 25;Mouse;Shot '10-opened';Dump '10-opened'
function Key($k,$name,$wait){$wsh.AppActivate('Audacity')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
$wsh.AppActivate('Audacity')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 5;Mouse;Shot '11-max';Dump '11-max'
Key '^a' '12-selectall' 2
Key '%f' '13-file-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%e' '14-edit-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%v' '15-view-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' '16-tools-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^,' '17-prefs' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^+e' '18-export' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^i' '19-import' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '{F1}' '20-f1' 2
Get-Process | Where-Object {$_.ProcessName -like 'audacity*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
