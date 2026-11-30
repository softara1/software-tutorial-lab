$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\vlc-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://download.videolan.org/videolan/vlc/3.0.24/win64/vlc-3.0.24-win64.exe'
try{Invoke-WebRequest $url -OutFile "$PWD\vlc-setup.exe" -UseBasicParsing}catch{Log ('dl fail '+$_)}
Log ('size '+(Get-Item "$PWD\vlc-setup.exe").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\vlc-setup.exe" -PassThru;Start-Sleep 20;Mouse;Shot 'w0-language';Dump 'w0-language'
$wsh.SendKeys('{ENTER}');Start-Sleep 4;Mouse;Shot 'w1-welcome';Dump 'w1-welcome'
for($i=2;$i -le 6;$i++){ $ok=(Pick 'Next >' 'inv') -or (Pick 'I Agree' 'inv'); if(!$ok){$wsh.SendKeys('{ENTER}')}; Start-Sleep 3;Mouse;Shot "w$i-page";Dump "w$i-page" }
Get-Process | Where-Object {$_.ProcessName -like 'vlc*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process "$PWD\vlc-setup.exe" -ArgumentList '/S' -PassThru
if(!$m.WaitForExit(600000)){Log 'install timeout'}else{Log "install exit $($m.ExitCode)"}
$exe='C:\Program Files\VideoLAN\VLC\vlc.exe'
Log ('exe exists '+(Test-Path $exe))
$d="$env:USERPROFILE\Videos";New-Item -ItemType Directory -Force $d|Out-Null
try{Invoke-WebRequest 'https://www.w3schools.com/html/mov_bbb.mp4' -OutFile "$d\sample.mp4" -UseBasicParsing}catch{Log ('mp4 fail '+$_)}
Log ('mp4 '+(Get-Item "$d\sample.mp4").Length)
Set-Content "$d\sample.srt" @('1','00:00:01,000 --> 00:00:04,000','Hello from the subtitle file','','2','00:00:05,000 --> 00:00:08,000','Second line')
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe -ArgumentList "`"$d\sample.mp4`"" ;Start-Sleep 12;[void](Pick 'Continue' 'inv');Start-Sleep 4;$wsh.AppActivate('VLC')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 6;Mouse;Shot '10-playing';Dump '10-playing'
function Key($k,$name,$wait){$wsh.AppActivate('VLC')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
Key '%m' '11-media-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%l' '12-playback-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%a' '13-audio-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%v' '14-video-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' '15-subtitle-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^e' '16-effects' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^p' '17-preferences' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^r' '18-convert' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^o' '19-open-media' 3
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^j' '20-media-info' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%w' '21-view-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%s' '22-tools-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Get-Process | Where-Object {$_.ProcessName -like 'vlc*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
