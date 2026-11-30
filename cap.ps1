$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}
[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(uint f,uint x,uint y,uint d,int e);}
"@
$out="$PWD\shots26"; New-Item -ItemType Directory -Force $out | Out-Null
function Full($n){ $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size); $bmp.Save("$out\$n-full.png"); $g.Dispose(); $bmp.Dispose() }
function Win($n,$title){ $p=Get-Process | Where-Object { $_.MainWindowTitle -like $title } | Select-Object -First 1
 if(-not $p){ Write-Host "no window $title"; return }
 $r=New-Object W+R; [W]::GetWindowRect($p.MainWindowHandle,[ref]$r)|Out-Null
 $w=$r.Rt-$r.L;$h=$r.B-$r.T; $bmp=New-Object System.Drawing.Bitmap $w,$h; $g=[System.Drawing.Graphics]::FromImage($bmp)
 $g.CopyFromScreen($r.L,$r.T,0,0,(New-Object System.Drawing.Size $w,$h)); $bmp.Save("$out\$n.png"); $g.Dispose();$bmp.Dispose(); Write-Host "win $n $w x $h" }
function Snap($n,$title){ Full $n; Win $n $title }
$wsh=New-Object -ComObject WScript.Shell
$base='https://github.com/ip7z/7zip/releases/download/26.06/7z2606-x64.exe'
Invoke-WebRequest $base -OutFile 7z.exe -UseBasicParsing
New-Item -ItemType Directory C:\demo -Force | Out-Null
'hello from Mansour' | Set-Content C:\demo\notes.txt
'second file' | Set-Content C:\demo\report.txt
$p=Start-Process "$PWD\7z.exe" -PassThru; Start-Sleep 6
Snap '01-installer' '*7-Zip*Setup*'
$wsh.AppActivate($p.Id)|Out-Null; Start-Sleep 1
$wsh.SendKeys('{ENTER}'); Start-Sleep 8; Snap '03-finish' '*7-Zip*'
$wsh.SendKeys('{ENTER}'); Start-Sleep 3
$fm='C:\Program Files\7-Zip\7zFM.exe'; $g='C:\Program Files\7-Zip\7zG.exe'; $z='C:\Program Files\7-Zip\7z.exe'
$q=Start-Process $fm -PassThru; Start-Sleep 5
$wsh.AppActivate($q.Id)|Out-Null; Start-Sleep 1
Snap '04-main' '7-Zip'
Stop-Process -Id $q.Id -Force
$q=Start-Process $fm -ArgumentList 'C:\demo' -PassThru; Start-Sleep 5
$wsh.AppActivate($q.Id)|Out-Null; Start-Sleep 1
Snap '05-demo-folder' '*demo*'
$wsh.SendKeys('^a'); Start-Sleep 1; Snap '06-selected' '*demo*'
Stop-Process -Id $q.Id -Force
$a=Start-Process $g -ArgumentList 'a','-ad','C:\demo\test.7z','C:\demo\notes.txt','C:\demo\report.txt' -PassThru; Start-Sleep 4
Snap '07-add-dialog' '*Add to Archive*'
Stop-Process -Id $a.Id -Force -ErrorAction SilentlyContinue
& $z a C:\demo\test.zip C:\demo\notes.txt C:\demo\report.txt | Out-Null
$e=Start-Process $g -ArgumentList 'x','-ad','C:\demo\test.zip' -WorkingDirectory 'C:\demo' -PassThru; Start-Sleep 4
Snap '09-extract-dialog' '*Extract*'
Stop-Process -Id $e.Id -Force -ErrorAction SilentlyContinue
$q=Start-Process $fm -ArgumentList 'C:\demo\test.zip' -PassThru; Start-Sleep 4
$wsh.AppActivate($q.Id)|Out-Null; Start-Sleep 1; $wsh.SendKeys('^a'); Start-Sleep 1
Snap '08-archive-open' '*test.zip*'
Stop-Process -Id $q.Id -Force
Start-Process explorer.exe 'C:\demo'; Start-Sleep 6
$wsh.AppActivate('demo')|Out-Null; Start-Sleep 1
[W]::SetCursorPos(335,250); [W]::mouse_event(2,0,0,0,0); [W]::mouse_event(4,0,0,0,0); Start-Sleep 1
$wsh.SendKeys('^a'); Start-Sleep 1; Full '10-explorer'
[W]::mouse_event(8,0,0,0,0); [W]::mouse_event(16,0,0,0,0); Start-Sleep 2; Full '11-rightclick'
[W]::SetCursorPos(437,497); [W]::mouse_event(2,0,0,0,0); [W]::mouse_event(4,0,0,0,0); Start-Sleep 2; Full '12-classic-menu'
$wsh.SendKeys('7'); Start-Sleep 1; $wsh.SendKeys('{RIGHT}'); Start-Sleep 2; Full '13-submenu'
$wsh.SendKeys('{DOWN}'); Start-Sleep 1; Full '14-submenu-b'
$wsh.SendKeys('{ESC}{ESC}{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) | Set-Content ($_.FullName+'.b64.txt') -NoNewline }
