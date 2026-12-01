$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);
[DllImport("dwmapi.dll")]public static extern int DwmGetWindowAttribute(IntPtr h,int a,out R r,int s);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\mw1-shots";New-Item -ItemType Directory -Force $out|Out-Null
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
$sh=New-Object -ComObject Shell.Application
function Full($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n-full.png");$g.Dispose();$bmp.Dispose()}
function WinShot($n,$h){$r=New-Object W+R;$null=[W]::DwmGetWindowAttribute($h,9,[ref]$r,16);if($r.Rt-$r.L -lt 100){$null=[W]::GetWindowRect($h,[ref]$r)};$w=$r.Rt-$r.L;$ht=$r.B-$r.T;if($w -lt 100){return $false};$bmp=New-Object Drawing.Bitmap $w,$ht;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($r.L,$r.T,0,0,(New-Object Drawing.Size $w,$ht));$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose();Log "$n window ${w}x$ht";return $true}
$apps=@(
 @{n='WizTree';c='wiztree';e='WizTree64.exe'},
 @{n='HWiNFO';c='hwinfo';e='HWiNFO64.exe'},
 @{n='GPU-Z';c='gpu-z';e='GPU-Z*.exe'},
 @{n='CPU-Z';c='cpu-z';e='cpuz.exe'},
 @{n='Shotcut';c='shotcut';e='shotcut.exe'},
 @{n='PeaZip';c='peazip';e='peazip.exe'},
 @{n='ImageGlass';c='imageglass';e='ImageGlass.exe'}
)
foreach($a in $apps){
 try{
 Log "== $($a.n)"
 & choco install $a.c -y --no-progress --limit-output 2>&1 | Select-Object -Last 4 | ForEach-Object{Log "choco $_"}
 $exe=(Get-ChildItem 'C:\Program Files','C:\Program Files (x86)','C:\ProgramData\chocolatey\lib',"$env:LOCALAPPDATA" -Recurse -Filter $a.e -ErrorAction SilentlyContinue|Where-Object{$_.FullName -notmatch 'unins|Uninstall'}|Select-Object -First 1).FullName
 Log "exe $exe"
 if(!$exe){continue}
 $sh.MinimizeAll();Start-Sleep 1
 $p=Start-Process $exe -PassThru -WorkingDirectory (Split-Path $exe)
 $h=[IntPtr]::Zero
 for($t=0;$t -lt 40;$t++){Start-Sleep 1;$p.Refresh();if($p.MainWindowHandle -ne [IntPtr]::Zero){$h=$p.MainWindowHandle;break}}
 Log "handle $h title $($p.MainWindowTitle)"
 Start-Sleep 8
 $p.Refresh();if($p.MainWindowHandle -ne [IntPtr]::Zero){$h=$p.MainWindowHandle}
 if($h -ne [IntPtr]::Zero){[W]::ShowWindow($h,9)|Out-Null;[W]::SetForegroundWindow($h)|Out-Null;Start-Sleep 2}
 [System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,760)
 Full $a.n
 if($h -ne [IntPtr]::Zero){$null=WinShot $a.n $h}
 Get-Process|Where-Object{$_.MainWindowTitle}|ForEach-Object{Log ("win "+$_.ProcessName+" | "+$_.MainWindowTitle)}
 Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
 }catch{Log "ERR $($a.n) $_"}
}
Get-ChildItem $out -Filter *.png | ForEach-Object {$b=[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName));$k=0;for($o=0;$o -lt $b.Length;$o+=600000){$l=[Math]::Min(600000,$b.Length-$o);Set-Content ($_.FullName+'.b64.p'+$k+'.txt') $b.Substring($o,$l) -NoNewline;$k++}}
