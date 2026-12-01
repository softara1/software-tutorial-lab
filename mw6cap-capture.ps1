$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,int f);[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(int f,int x,int y,int d,int e);[DllImport("user32.dll")]public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool r);
[DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(IntPtr h,int a,out R r,int s);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\mw6-shots";New-Item -ItemType Directory -Force $out|Out-Null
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

function Find2($f){$r=Get-ChildItem 'C:\Program Files','C:\Program Files (x86)','C:\Users\runneradmin\AppData\Local','C:\ProgramData\chocolatey\lib' -Recurse -Filter $f -ErrorAction SilentlyContinue|Select-Object -First 1;if($r){return $r.FullName};return $null}
function Names(){$c=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);$l=@();foreach($e in $c){try{$l+=$e.Current.Name}catch{}};Log ("tops: "+($l -join ' | '))}
function Grab($n,$pat,$wait){$h=[IntPtr]::Zero;for($t=0;$t -lt $wait;$t++){Start-Sleep 2;$h=TopWin $pat;if($h -ne [IntPtr]::Zero){break}};Names;if($h -ne [IntPtr]::Zero){Start-Sleep 6;[W]::ShowWindow($h,9)|Out-Null;[W]::SetForegroundWindow($h)|Out-Null;Start-Sleep 3;[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1010,760);Full $n;$null=WinShot $n $h}else{Full $n;Log "$n nowin"}}
$list=@(
 @{n='SumatraPDF';c='sumatrapdf';f='SumatraPDF.exe';pat='*SumatraPDF*';p='SumatraPDF'},
 @{n='HWiNFO';c='hwinfo';f='HWiNFO64.EXE';pat='*HWiNFO*';p='HWiNFO64'},
 @{n='KeePassXC';c='keepassxc';f='KeePassXC.exe';pat='*KeePassXC*';p='KeePassXC'},
 @{n='ImageGlass';c='imageglass';f='ImageGlass.exe';pat='*ImageGlass*';p='ImageGlass'},
 @{n='Bitwarden';c='bitwarden';f='Bitwarden.exe';pat='*Bitwarden*';p='Bitwarden'},
 @{n='Blender';c='blender';f='blender.exe';pat='*Blender*';p='blender'}
)
foreach($a in $list){try{Log "== $($a.n)";Inst $a.c;$e=Find2 $a.f;Log "exe $e";if(!$e){continue};Start-Process $e -WorkingDirectory (Split-Path $e);Start-Sleep 12;$null=ClickEl 'OK';$null=ClickEl 'Close';if($a.n -eq 'HWiNFO'){$null=Pick 'Start';Start-Sleep 20;$null=Pick 'Close'}else{Start-Sleep 8};Grab $a.n $a.pat 25;Stop-Process -Name $a.p -Force -ErrorAction SilentlyContinue}catch{Log "ERR $($a.n) $_"}}
Get-ChildItem $out -Filter *.png | Where-Object{$_.Name -notlike "*-full.png"} | ForEach-Object {$b=[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName));$k=0;for($o=0;$o -lt $b.Length;$o+=600000){$l=[Math]::Min(600000,$b.Length-$o);Set-Content ($_.FullName+'.b64.p'+$k+'.txt') $b.Substring($o,$l) -NoNewline;$k++}}
