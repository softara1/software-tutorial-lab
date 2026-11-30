$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type @"
using System;using System.Runtime.InteropServices;
public class SXW{[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct R{public int L,T,Rt,B;}}
"@
$out="$PWD\pdf24-shots2";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name,$pat){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){if($pat -eq 'sel'){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()}else{$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()};return $true}}catch{}};return $false}
$base='https://download.pdf24.org/'
Invoke-WebRequest ($base+'pdf24-creator-11.36.1-x64.exe') -OutFile "$PWD\pdf24-setup.exe" -UseBasicParsing
Invoke-WebRequest ($base+'pdf24-creator-11.36.1-x64.msi') -OutFile "$PWD\pdf24.msi" -UseBasicParsing
# Real wizard pages; stop before Install.
$p=Start-Process "$PWD\pdf24-setup.exe" -PassThru;Start-Sleep 25;Mouse;Shot 'w1-license';Dump 'w1-license'
Pick 'I accept the agreement' 'sel'|Out-Null;Start-Sleep 1;Shot 'w2-accepted';Dump 'w2-accepted'
for($i=3;$i -le 8;$i++){ if(Pick 'Next' 'inv'){Start-Sleep 3;Mouse;Shot "w$i-page";Dump "w$i-page"}else{break} }
Get-Process | Where-Object {$_.ProcessName -like 'pdf24*' -or $_.ProcessName -like '*setup*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$m=Start-Process msiexec.exe -ArgumentList "/i `"$PWD\pdf24.msi`" /qn /norestart" -PassThru
if(!$m.WaitForExit(900000)){Log 'msi timeout'}else{Log "msi exit $($m.ExitCode)"}
# Sample PDFs
function MkPdf($path,$text){$c="BT /F1 36 Tf 80 700 Td ($text) Tj ET";$o=@("<< /Type /Catalog /Pages 2 0 R >>","<< /Type /Pages /Kids [3 0 R] /Count 1 >>","<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>","<< /Length $($c.Length) >>`nstream`n$c`nendstream","<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>");$s="%PDF-1.4`n";$off=@();for($i=0;$i -lt $o.Count;$i++){$off+=$s.Length;$s+="$($i+1) 0 obj`n$($o[$i])`nendobj`n"};$x=$s.Length;$s+="xref`n0 6`n0000000000 65535 f `n";foreach($f in $off){$s+=("{0:D10} 00000 n `n" -f $f)};$s+="trailer`n<< /Size 6 /Root 1 0 R >>`nstartxref`n$x`n%%EOF`n";[IO.File]::WriteAllText($path,$s,[Text.Encoding]::ASCII)}
$d="$env:USERPROFILE\Documents";MkPdf "$d\Sample-1.pdf" 'Sample PDF one - no private data';MkPdf "$d\Sample-2.pdf" 'Sample PDF two - no private data'
function App($exe,$ar,$name,$wait){if($ar){$pr=Start-Process "C:\Program Files\PDF24\$exe" -ArgumentList $ar -PassThru}else{$pr=Start-Process "C:\Program Files\PDF24\$exe" -PassThru};Start-Sleep $wait;Mouse;Shot $name;Dump $name;return $pr}
$l=Start-Process 'C:\Program Files\PDF24\pdf24-Launcher.exe' -PassThru;Start-Sleep 20;Mouse;Shot '10-launcher';Dump '10-launcher'
$a=App 'pdf24-Creator.exe' "`"$d\Sample-1.pdf`" `"$d\Sample-2.pdf`"" '11-creator' 20
$a=App 'pdf24-Compress.exe' "`"$d\Sample-1.pdf`"" '12-compress' 15
$a=App 'pdf24-Reader.exe' "`"$d\Sample-1.pdf`"" '13-reader' 15
$a=App 'pdf24-Toolbox.exe' '' '14-toolbox' 20
$a=App 'pdf24-Ocr.exe' "`"$d\Sample-1.pdf`"" '15-ocr' 15
$a=App 'pdf24-Settings.exe' '' '16-settings' 15
$a=App 'pdf24-Assistant.exe' '' '17-assistant' 15
Get-Process | Where-Object {$_.ProcessName -like 'pdf24*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
