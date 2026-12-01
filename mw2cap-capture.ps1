$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);[DllImport("user32.dll")]public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool r);
[DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(IntPtr h,int a,out R r,int s);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\mw2-shots";New-Item -ItemType Directory -Force $out|Out-Null
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
$sh=New-Object -ComObject Shell.Application
function Full($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n-full.png");$g.Dispose();$bmp.Dispose()}
function WinShot($n,$h){$r=New-Object W+R;$null=[W]::DwmGetWindowAttribute($h,9,[ref]$r,16);if($r.Rt-$r.L -lt 100){$null=[W]::GetWindowRect($h,[ref]$r)};$w=$r.Rt-$r.L;$ht=$r.B-$r.T;if($w -lt 100){return $false};$bmp=New-Object Drawing.Bitmap $w,$ht;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($r.L,$r.T,0,0,(New-Object Drawing.Size $w,$ht));$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose();Log "$n window ${w}x$ht";return $true}

function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function FindWin($pname,$wait){for($t=0;$t -lt $wait;$t++){Start-Sleep 1;$q=Get-Process -Name $pname -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowHandle -ne [IntPtr]::Zero}|Select-Object -First 1;if($q){return $q}};return $null}
function Snap($n,$q,$fit){$h=$q.MainWindowHandle;[W]::ShowWindow($h,9)|Out-Null;if($fit){[W]::MoveWindow($h,0,0,1000,700,$true)|Out-Null};[W]::SetForegroundWindow($h)|Out-Null;Start-Sleep 3;[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1010,760);Full $n;$null=WinShot $n $h;Log "title $($q.MainWindowTitle)"}
function Inst($c){& choco install $c -y --no-progress --limit-output 2>&1 | Select-Object -Last 2 | ForEach-Object{Log "choco $_"}}
function Exe($f){(Get-ChildItem 'C:\Program Files','C:\Program Files (x86)','C:\ProgramData\chocolatey\lib' -Recurse -Filter $f -ErrorAction SilentlyContinue|Where-Object{$_.FullName -notmatch 'unins|Uninstall'}|Select-Object -First 1).FullName}
$sh.MinimizeAll()
# WizTree
try{Log '== WizTree';Inst 'wiztree';$e=Exe 'WizTree64.exe';Start-Process $e;$q=FindWin 'WizTree64' 30;Start-Sleep 5;$q.Refresh();Snap 'WizTree' $q $true;Stop-Process -Name WizTree64 -Force}catch{Log "ERR $_"}
# PeaZip
try{Log '== PeaZip';Inst 'peazip';$e=Exe 'peazip.exe';Start-Process $e;$q=FindWin 'peazip' 30;Start-Sleep 5;$q.Refresh();Snap 'PeaZip' $q $true;Stop-Process -Name peazip -Force}catch{Log "ERR $_"}
# Shotcut
try{Log '== Shotcut';Inst 'shotcut';$e=Exe 'shotcut.exe';Start-Process $e;$q=FindWin 'shotcut' 90;Start-Sleep 10;$q.Refresh();Snap 'Shotcut' $q $true;Stop-Process -Name shotcut -Force}catch{Log "ERR $_"}
# HWiNFO
try{Log '== HWiNFO';Inst 'hwinfo';$e=Exe 'HWiNFO64.EXE';Start-Process $e;$q=FindWin 'HWiNFO64' 30;Start-Sleep 4;$ok=Pick 'Start';Log "start $ok";Start-Sleep 20;Get-Process HWiNFO64|ForEach-Object{Log ("hw "+$_.MainWindowTitle)};$q=Get-Process HWiNFO64|Where-Object{$_.MainWindowHandle -ne [IntPtr]::Zero}|Select-Object -First 1;Snap 'HWiNFO' $q $false;Stop-Process -Name HWiNFO64 -Force}catch{Log "ERR $_"}
# GPU-Z
try{Log '== GPU-Z';Inst 'gpu-z';$e=Exe 'GPU-Z*.exe';$p=Start-Process $e -PassThru;$q=FindWin $p.ProcessName 30;Start-Sleep 3;$ok=Pick 'No*';Log "no $ok";Start-Sleep 10;$q=FindWin $p.ProcessName 20;Snap 'GPU-Z' $q $false;Stop-Process -Name $p.ProcessName -Force}catch{Log "ERR $_"}
# CPU-Z
try{Log '== CPU-Z';Inst 'cpu-z';$e=Exe 'cpuz.exe';Start-Process $e;Start-Sleep 25;$q=FindWin 'cpuz' 30;Start-Sleep 5;$q.Refresh();Snap 'CPU-Z' $q $false;Stop-Process -Name cpuz -Force}catch{Log "ERR $_"}
# ImageGlass
try{Log '== ImageGlass';$e=Exe 'ImageGlass.exe';Log "exe $e";if(!$e){$e='ImageGlass.exe'};Start-Process $e;$q=FindWin 'ImageGlass' 60;Start-Sleep 8;if($q){$q.Refresh();Snap 'ImageGlass' $q $true}else{Full 'ImageGlass'};Stop-Process -Name ImageGlass -Force -ErrorAction SilentlyContinue}catch{Log "ERR $_"}
Get-ChildItem $out -Filter *.png | ForEach-Object {$b=[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName));$k=0;for($o=0;$o -lt $b.Length;$o+=600000){$l=[Math]::Min(600000,$b.Length-$o);Set-Content ($_.FullName+'.b64.p'+$k+'.txt') $b.Substring($o,$l) -NoNewline;$k++}}
