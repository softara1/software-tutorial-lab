$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,int f);[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);[DllImport("user32.dll")]public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool r);
[DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(IntPtr h,int a,out R r,int s);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\mw4-shots";New-Item -ItemType Directory -Force $out|Out-Null
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
$sh=New-Object -ComObject Shell.Application
function Full($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n-full.png");$g.Dispose();$bmp.Dispose()}
function WinShot($n,$h){$r=New-Object W+R;$null=[W]::DwmGetWindowAttribute($h,9,[ref]$r,16);if($r.Rt-$r.L -lt 100){$null=[W]::GetWindowRect($h,[ref]$r)};$w=$r.Rt-$r.L;$ht=$r.B-$r.T;if($w -lt 100){return $false};$bmp=New-Object Drawing.Bitmap $w,$ht;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($r.L,$r.T,0,0,(New-Object Drawing.Size $w,$ht));$bmp.Save("$out\$n-scr.png");$g.Dispose();$bmp.Dispose();$r2=New-Object W+R;$null=[W]::GetWindowRect($h,[ref]$r2);$w2=$r2.Rt-$r2.L;$h2=$r2.B-$r2.T;$b2=New-Object Drawing.Bitmap $w2,$h2;$g2=[Drawing.Graphics]::FromImage($b2);$dc=$g2.GetHdc();$ok=[W]::PrintWindow($h,$dc,2);$g2.ReleaseHdc($dc);$g2.Dispose();$b2.Save("$out\$n.png");$b2.Dispose();Log "$n window ${w}x$ht pw=$ok";return $true}

function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function FindWin($pname,$wait){for($t=0;$t -lt $wait;$t++){Start-Sleep 1;$q=Get-Process -Name $pname -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowHandle -ne [IntPtr]::Zero}|Select-Object -First 1;if($q){return $q}};return $null}
function Snap($n,$q,$fit){$h=$q.MainWindowHandle;[W]::ShowWindow($h,9)|Out-Null;if($fit){[W]::MoveWindow($h,0,0,1000,700,$true)|Out-Null};[W]::SetForegroundWindow($h)|Out-Null;Start-Sleep 3;[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1010,760);Full $n;$null=WinShot $n $h;Log "title $($q.MainWindowTitle)"}
function Inst($c){& choco install $c -y --no-progress --limit-output 2>&1 | Select-Object -Last 2 | ForEach-Object{Log "choco $_"}}
function Exe($f){(Get-ChildItem 'C:\Program Files','C:\Program Files (x86)','C:\ProgramData\chocolatey\lib' -Recurse -Filter $f -ErrorAction SilentlyContinue|Where-Object{$_.FullName -notmatch 'unins|Uninstall'}|Select-Object -First 1).FullName}

function ClickEl($pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $pat -and $e.Current.BoundingRectangle.Width -gt 0){$r=$e.Current.BoundingRectangle;[W]::SetCursorPos([int]($r.X+$r.Width/2),[int]($r.Y+$r.Height/2))|Out-Null;Start-Sleep -Milliseconds 300;[W]::mouse_event(2,0,0,0,0);[W]::mouse_event(4,0,0,0,0);return $true}}catch{}};return $false}
function TopWin($pat){$c=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $c){try{if($e.Current.Name -like $pat -and $e.Current.NativeWindowHandle -ne 0){return [IntPtr]$e.Current.NativeWindowHandle}}catch{}};return [IntPtr]::Zero}
$sh.MinimizeAll()
New-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -Force|Out-Null;Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' ToastEnabled 0 -Type DWord;Stop-Process -Name ShellExperienceHost -Force -ErrorAction SilentlyContinue
function Keys($k){[System.Windows.Forms.SendKeys]::SendWait($k)}
# HWiNFO
try{Log '== HWiNFO';Inst 'hwinfo';$e=Exe 'HWiNFO64.EXE';Start-Process $e;$q=FindWin 'HWiNFO64' 30;Start-Sleep 4;$null=Pick 'Start';Start-Sleep 25;$null=Pick 'Close';Start-Sleep 3;$null=ClickEl 'Close';Start-Sleep 3;$h=TopWin '*System Summary*';Log "summary $h";if($h -ne [IntPtr]::Zero){[W]::ShowWindow($h,9)|Out-Null;[W]::MoveWindow($h,0,0,1000,700,$true)|Out-Null;[W]::SetForegroundWindow($h)|Out-Null;Start-Sleep 3;[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1010,760);Full 'HWiNFO';$null=WinShot 'HWiNFO' $h}else{Full 'HWiNFO'};Stop-Process -Name HWiNFO64 -Force}catch{Log "ERR $_"}
# GPU-Z
try{Log '== GPU-Z';Inst 'gpu-z';$e=Exe 'GPU-Z*.exe';$p=Start-Process $e -PassThru;$q=FindWin $p.ProcessName 30;Start-Sleep 3;$d=TopWin '*GPU-Z*';if($d -ne [IntPtr]::Zero){[W]::SetForegroundWindow($d)|Out-Null;Start-Sleep 1;Keys '{DOWN}';Start-Sleep 1;Keys '{ENTER}'};Log 'gpuz keys';Start-Sleep 12;$q=FindWin $p.ProcessName 20;Snap 'GPU-Z' $q $false;Log "gpuz title $($q.MainWindowTitle)";Stop-Process -Name $p.ProcessName -Force}catch{Log "ERR $_"}
# CPU-Z
try{Log '== CPU-Z';Inst 'cpu-z';$e=Exe 'cpuz.exe';Start-Process $e;$q=$null;for($t=0;$t -lt 90;$t++){Start-Sleep 2;$q=Get-Process cpuz -ErrorAction SilentlyContinue|Where-Object{$_.MainWindowTitle -like '*CPU-Z*'}|Select-Object -First 1;if($q){break}};Log "cpuz $($q.MainWindowTitle)";Start-Sleep 5;if($q){Snap 'CPU-Z' $q $false}else{Full 'CPU-Z'};Stop-Process -Name cpuz -Force -ErrorAction SilentlyContinue}catch{Log "ERR $_"}
# ImageGlass
try{Log '== ImageGlass';Get-AppxPackage *ImageGlass* | ForEach-Object{Log ("appx "+$_.InstallLocation)};$e=Exe 'ImageGlass.exe';Log "exe $e";Get-ChildItem 'C:\Users\runneradmin\AppData\Local','C:\Program Files\WindowsApps' -Recurse -Filter 'ImageGlass*.exe' -ErrorAction SilentlyContinue|Select-Object -First 3|ForEach-Object{Log ("found "+$_.FullName)};if($e){Start-Process $e;$q=FindWin 'ImageGlass' 60;Start-Sleep 8;if($q){$q.Refresh();Snap 'ImageGlass' $q $true}};Stop-Process -Name ImageGlass -Force -ErrorAction SilentlyContinue}catch{Log "ERR $_"}
$more=@(
 @{n='SumatraPDF';c='sumatrapdf';f='SumatraPDF.exe';p='SumatraPDF'},
 @{n='7-Zip';c='7zip';f='7zFM.exe';p='7zFM'},
 @{n='PuTTY';c='putty';f='putty.exe';p='putty'},
 @{n='FileZilla';c='filezilla';f='filezilla.exe';p='filezilla'},
 @{n='KeePassXC';c='keepassxc';f='KeePassXC.exe';p='KeePassXC'},
 @{n='BleachBit';c='bleachbit';f='bleachbit.exe';p='bleachbit'},
 @{n='Blender';c='blender';f='blender.exe';p='blender'},
 @{n='ShareX';c='sharex';f='ShareX.exe';p='ShareX'},
 @{n='Bitwarden';c='bitwarden';f='Bitwarden.exe';p='Bitwarden'}
)
foreach($a in $more){try{Log "== $($a.n)";Inst $a.c;$e=Exe $a.f;Log "exe $e";if(!$e){continue};Start-Process $e -WorkingDirectory (Split-Path $e);$q=FindWin $a.p 90;Start-Sleep 8;$null=ClickEl 'Text is okay';Start-Sleep 2;$null=ClickEl 'OK';Start-Sleep 2;if($q){$q.Refresh();Snap $a.n $q $false}else{Full $a.n;Log 'nowin'};Stop-Process -Name $a.p -Force -ErrorAction SilentlyContinue}catch{Log "ERR $($a.n) $_"}}
Get-ChildItem $out -Filter *.png | Where-Object{$_.Name -notlike "*-full.png"} | ForEach-Object {$b=[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName));$k=0;for($o=0;$o -lt $b.Length;$o+=600000){$l=[Math]::Min(600000,$b.Length-$o);Set-Content ($_.FullName+'.b64.p'+$k+'.txt') $b.Substring($o,$l) -NoNewline;$k++}}
