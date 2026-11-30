$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\npp-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.9.9.1/npp.8.9.9.1.Installer.x64.exe'
Invoke-WebRequest $url -OutFile "$PWD\npp-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\npp-setup.exe").Length)
# Real wizard pages, stop before Install.
$p=Start-Process "$PWD\npp-setup.exe" -PassThru;Start-Sleep 20;Mouse;Shot 'w0-language';Dump 'w0-language'
$wsh.SendKeys('{ENTER}');Start-Sleep 4;Mouse;Shot 'w1-welcome';Dump 'w1-welcome'
for($i=2;$i -le 7;$i++){ $ok=(Pick 'Next >' 'inv') -or (Pick 'I Agree' 'inv'); if(!$ok){$wsh.SendKeys('{ENTER}')}; Start-Sleep 3;Mouse;Shot "w$i-page";Dump "w$i-page" }
Get-Process | Where-Object {$_.ProcessName -like 'npp*' -or $_.ProcessName -like '*setup*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process "$PWD\npp-setup.exe" -ArgumentList '/S' -PassThru
if(!$m.WaitForExit(600000)){Log 'install timeout'}else{Log "install exit $($m.ExitCode)"}
$exe='C:\Program Files\Notepad++\notepad++.exe'
Log ('exe exists '+(Test-Path $exe))
$d="$env:USERPROFILE\Documents"
Set-Content "$d\notes.txt" @('Shopping list','Milk','Bread','Rice','Tea','','Meeting notes: call Sam on Monday.')
Set-Content "$d\hello.py" @('def greet(name):','    print("Hello, " + name)','','for n in ["Ali","Sara","Omar"]:','    greet(n)')
Start-Process $exe -ArgumentList "`"$d\hello.py`" `"$d\notes.txt`"" ;Start-Sleep 12;Mouse;Shot '10-main';Dump '10-main'
function Key($k,$name,$wait){$wsh.AppActivate('Notepad++')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
Key '%l' '11-language-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%n' '12-encoding-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^f' '13-find' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^h' '14-replace' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^+f' '15-find-in-files' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t{ENTER}' '16-preferences' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '%t{DOWN}{ENTER}' '17-style-configurator' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '%p{ENTER}' '18-plugins-admin' 6
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '%v' '19-view-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^+s' '20-save-as' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Get-Process | Where-Object {$_.ProcessName -like 'notepad++*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
