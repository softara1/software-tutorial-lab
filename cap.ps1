$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);
[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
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
Get-Item 7z.exe | Select-Object Length | Out-Host
New-Item -ItemType Directory C:\demo -Force | Out-Null
'hello from Mansour' | Set-Content C:\demo\notes.txt
'second file' | Set-Content C:\demo\report.txt
$p=Start-Process "$PWD\7z.exe" -PassThru; Start-Sleep 6
Snap '01-installer' '*7-Zip*Setup*'
$wsh.AppActivate($p.Id)|Out-Null; Start-Sleep 1
$wsh.SendKeys('{ENTER}'); Start-Sleep 1; Snap '02-installing' '*7-Zip*'
Start-Sleep 7; Snap '03-finish' '*7-Zip*'
$wsh.SendKeys('{ENTER}'); Start-Sleep 3
$fm='C:\Program Files\7-Zip\7zFM.exe'; Write-Host "installed $(Test-Path $fm)"
$q=Start-Process $fm -PassThru; Start-Sleep 5
$wsh.AppActivate($q.Id)|Out-Null; Start-Sleep 1
Snap '04-main' '7-Zip'
$wsh.SendKeys('%d'); Start-Sleep 1; $wsh.SendKeys('C:\demo{ENTER}'); Start-Sleep 2
Snap '05-demo-folder' '*demo*'
$wsh.SendKeys('^a'); Start-Sleep 1; Snap '06-selected' '*demo*'
$wsh.SendKeys('%a'); Start-Sleep 3
Snap '07-add-dialog' 'Add to Archive'
$wsh.SendKeys('{ESC}'); Start-Sleep 1
& 'C:\Program Files\7-Zip\7z.exe' a C:\demo\test.zip C:\demo\notes.txt C:\demo\report.txt | Out-Null
Stop-Process -Id $q.Id -Force -ErrorAction SilentlyContinue
$q=Start-Process $fm -ArgumentList 'C:\demo\test.zip' -PassThru; Start-Sleep 4
$wsh.AppActivate($q.Id)|Out-Null; Start-Sleep 1
Snap '08-archive-open' '*test.zip*'
$wsh.SendKeys('^a'); Start-Sleep 1; $wsh.SendKeys('%e'); Start-Sleep 3
Snap '09-extract-dialog' 'Copy'
$wsh.SendKeys('{ESC}'); Start-Sleep 1
Stop-Process -Name 7zFM -Force -ErrorAction SilentlyContinue
Start-Process explorer.exe 'C:\demo'; Start-Sleep 6
$wsh.AppActivate('demo')|Out-Null; Start-Sleep 1
$wsh.SendKeys('{TAB}'); Start-Sleep 1; Full '10-explorer'
$wsh.SendKeys('+{F10}'); Start-Sleep 2; Full '11-rightclick'
$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) | Set-Content ($_.FullName+'.b64.txt') -NoNewline }
