$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\pdf24-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
$base='https://download.pdf24.org/'
Invoke-WebRequest ($base+'pdf24-creator-11.36.1-x64.exe') -OutFile "$PWD\pdf24-setup.exe" -UseBasicParsing
Invoke-WebRequest ($base+'pdf24-creator-11.36.1-x64.msi') -OutFile "$PWD\pdf24.msi" -UseBasicParsing
Log ('sizes '+(Get-Item "$PWD\pdf24-setup.exe").Length+' '+(Get-Item "$PWD\pdf24.msi").Length)
# Wizard pages from the real installer, then stop it.
$p=Start-Process "$PWD\pdf24-setup.exe" -PassThru;Start-Sleep 25;Shot '01-setup';Dump '01-setup'
$wsh.SendKeys('{ENTER}');Start-Sleep 3;Shot '02-setup-next';Dump '02-setup-next'
$wsh.SendKeys('{ENTER}');Start-Sleep 3;Shot '03-setup-next';Dump '03-setup-next'
Get-Process | Where-Object {$_.ProcessName -like 'pdf24*' -or $_.ProcessName -like '*setup*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process msiexec.exe -ArgumentList "/i `"$PWD\pdf24.msi`" /qn /norestart" -PassThru
if(!$m.WaitForExit(900000)){Log 'msi timeout'}else{Log "msi exit $($m.ExitCode)"}
Get-ChildItem 'C:\Program Files\PDF24','C:\Program Files (x86)\PDF24' -Filter *.exe -ErrorAction SilentlyContinue|ForEach-Object{$_.FullName}|Set-Content "$out\exes.txt"
$l=(Get-ChildItem 'C:\Program Files\PDF24' -Filter 'pdf24-Launcher.exe' -Recurse -ErrorAction SilentlyContinue|Select-Object -First 1).FullName
Log "launcher $l"
if($l){Start-Process $l;Start-Sleep 20;Shot '04-launcher';Dump '04-launcher'}
Get-Process | Where-Object {$_.ProcessName -like 'pdf24*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Shot '05-after';Dump '05-after'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
