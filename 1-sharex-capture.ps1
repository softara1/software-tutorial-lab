$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\sharex-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function InvokeName($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$p=$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern);$p.Invoke();return $true}}catch{}};return $false}
Invoke-WebRequest 'https://github.com/ShareX/ShareX/releases/download/v22.5.0/ShareX-22.5.0-setup-x64.exe' -OutFile "$PWD\ShareX-setup.exe" -UseBasicParsing
$p=Start-Process "$PWD\ShareX-setup.exe" -PassThru;Start-Sleep 7;Shot '01-setup';Dump '01-setup'
$wsh.SendKeys('{ENTER}');Shot '02-license';Dump '02-license'
$wsh.SendKeys('%a');$wsh.SendKeys('%n');Shot '03-location';Dump '03-location'
$wsh.SendKeys('%n');Shot '04-options';Dump '04-options'
Get-Process | Where-Object {$_.ProcessName -like '*ShareX*setup*' -or $_.Id -eq $p.Id}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Process "$PWD\ShareX-setup.exe" -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /MERGETASKS="!desktopicon,!autorun"' -Wait
Get-Process ShareX -ErrorAction SilentlyContinue |Stop-Process -Force
$exe='C:\Program Files\ShareX\ShareX.exe';if(!(Test-Path $exe)){$exe=(Get-ChildItem 'C:\Program Files' -Filter ShareX.exe -Recurse -ErrorAction SilentlyContinue|Select-Object -First 1).FullName}
$p=Start-Process $exe -ArgumentList '-portable' -PassThru;Start-Sleep 12;Shot '05-main';Dump '05-main'
# Capture a task menu, then dismiss. No capture task is executed here.
InvokeName 'After capture tasks'|Out-Null;Shot '06-after-capture';Dump '06-after-capture';$wsh.SendKeys('{ESC}')
InvokeName 'Capture'|Out-Null;Shot '07-capture-menu';Dump '07-capture-menu';$wsh.SendKeys('{ESC}')
# Harmless sample image for the built-in editor.
$b=New-Object Drawing.Bitmap 960,600;$g=[Drawing.Graphics]::FromImage($b);$g.Clear([Drawing.Color]::White);$f=New-Object Drawing.Font 'Segoe UI',24;$g.DrawString('Tutorial sample - no private information',$f,[Drawing.Brushes]::DarkBlue,40,40);$g.DrawRectangle([Drawing.Pens]::SteelBlue,40,140,500,260);$g.DrawString('Select the useful part',$f,[Drawing.Brushes]::Black,70,220);$b.Save("$PWD\sample.png");$g.Dispose();$b.Dispose()
Start-Process $exe -ArgumentList '-ImageEditor',"`"$PWD\sample.png`"";Start-Sleep 7;Shot '08-editor';Dump '08-editor'
$wsh.SendKeys('a');Shot '09-arrow-tool';Dump '09-arrow-tool'
$wsh.SendKeys('t');Shot '10-text-tool';Dump '10-text-tool'
$wsh.SendKeys('n');Shot '11-number-tool';Dump '11-number-tool'
$wsh.SendKeys('c');Shot '12-crop-tool';Dump '12-crop-tool'
$wsh.SendKeys('^+s');Shot '13-save-as';Dump '13-save-as';$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
