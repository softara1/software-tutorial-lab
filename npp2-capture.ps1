$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\npp2-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$url='https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.9.9.1/npp.8.9.9.1.Installer.x64.exe'
Invoke-WebRequest $url -OutFile "$PWD\npp-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\npp-setup.exe").Length)
Invoke-WebRequest $url -OutFile "$PWD\npp-setup.exe" -UseBasicParsing
$m=Start-Process "$PWD\npp-setup.exe" -ArgumentList '/S' -PassThru
if(!$m.WaitForExit(600000)){Log 'install timeout'}else{Log "install exit $($m.ExitCode)"}
$exe='C:\Program Files\Notepad++\notepad++.exe'
$d="$env:USERPROFILE\Documents"
Set-Content "$d\notes.txt" @('Shopping list','Milk','Bread','Rice','Tea','','Meeting notes: call Sam on Monday.')
Set-Content "$d\hello.py" @('def greet(name):','    print("Hello, " + name)','','for n in ["Ali","Sara","Omar"]:','    greet(n)')
Start-Process $exe -ArgumentList "`"$d\notes.txt`" `"$d\hello.py`"" ;Start-Sleep 12;Mouse;Shot '21-python';Dump '21-python'
function Key($k,$name,$wait){$wsh.AppActivate('Notepad++')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
$wsh.AppActivate('Notepad++')|Out-Null;Start-Sleep 1;[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(400,300);Start-Sleep 1
$wsh.SendKeys('{ESC}');Start-Sleep 1;$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '^f' '22-find' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^%s' '24-save-as' 4
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '%p{DOWN}{DOWN}{DOWN}{DOWN}{ENTER}' '23-plugins-admin' 10
$wsh.SendKeys('{ESC}');Start-Sleep 2
Key '^g' '25-goto' 3
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%r' '26-run-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '%t' '27-settings-menu' 2
$wsh.SendKeys('{ESC}');Start-Sleep 1
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
