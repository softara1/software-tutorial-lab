$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\sm-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
function Key($k,$name,$wait){$wsh.AppActivate('SumatraPDF')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
$url='https://www.sumatrapdfreader.org/dl/rel/3.6.1/SumatraPDF-3.6.1-64-install.exe'
Invoke-WebRequest $url -OutFile "$PWD\sumatra-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\sumatra-setup.exe").Length)
# sample pdf
function Pg($t){$s="BT /F1 28 Tf 72 700 Td ($t) Tj ET BT /F1 14 Tf 72 650 Td (SumatraPDF is a free and fast PDF reader.) Tj ET BT /F1 14 Tf 72 620 Td (Use Ctrl+F to find words in this document.) Tj ET";$s}
$objs=@();$objs+='<< /Type /Catalog /Pages 2 0 R >>';$objs+='<< /Type /Pages /Kids [3 0 R 5 0 R 7 0 R] /Count 3 >>'
$objs+='<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 9 0 R >> >> >>'
$c1=Pg 'Sample Document - Page 1';$objs+="<< /Length $($c1.Length) >>`nstream`n$c1`nendstream"
$objs+='<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 6 0 R /Resources << /Font << /F1 9 0 R >> >> >>'
$c2=Pg 'Sample Document - Page 2';$objs+="<< /Length $($c2.Length) >>`nstream`n$c2`nendstream"
$objs+='<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 8 0 R /Resources << /Font << /F1 9 0 R >> >> >>'
$c3=Pg 'Sample Document - Page 3';$objs+="<< /Length $($c3.Length) >>`nstream`n$c3`nendstream"
$objs+='<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>'
$sb=New-Object Text.StringBuilder;[void]$sb.Append("%PDF-1.4`n");$offs=@()
for($i=0;$i -lt $objs.Count;$i++){$offs+=$sb.Length;[void]$sb.Append("$($i+1) 0 obj`n$($objs[$i])`nendobj`n")}
$xr=$sb.Length;[void]$sb.Append("xref`n0 $($objs.Count+1)`n0000000000 65535 f `n");foreach($o in $offs){[void]$sb.Append(('{0:0000000000} 00000 n ' -f $o)+"`n")}
[void]$sb.Append("trailer`n<< /Size $($objs.Count+1) /Root 1 0 R >>`nstartxref`n$xr`n%%EOF`n")
[IO.File]::WriteAllText("$PWD\sample.pdf",$sb.ToString(),[Text.Encoding]::ASCII)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\sumatra-setup.exe" -PassThru;Start-Sleep 10;Mouse;Shot 'i0-start';Dump 'i0-start'
$o=Pick '*Options*';Log "options $o";Start-Sleep 3;Mouse;Shot 'i1-options';Dump 'i1-options'
$null=Pick '*OK*';Start-Sleep 2
$ok=Pick '*Install SumatraPDF*';Log "install $ok";if(!$ok){$wsh.SendKeys('{ENTER}')};Start-Sleep 20;Mouse;Shot 'i2-after';Dump 'i2-after'
Start-Sleep 5;Get-Process | ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-Process SumatraPDF*,SumatraPDF-install* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 3
$exe=(Get-ChildItem "$env:LOCALAPPDATA\SumatraPDF","C:\Program Files\SumatraPDF" -Recurse -Filter 'SumatraPDF.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe $exe"
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe;Start-Sleep 8;Mouse;Shot 'a0-home';Dump 'a0-home'
Get-Process SumatraPDF*|Stop-Process -Force;Start-Sleep 2
Start-Process $exe -ArgumentList "$PWD\sample.pdf";Start-Sleep 8;Mouse;Shot 'a1-doc';Dump 'a1-doc'
$wsh.AppActivate('SumatraPDF')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 4;Mouse;Shot 'a2-max';Dump 'a2-max'
Key '^f' 'a3-find' 2;$wsh.SendKeys('PDF{ENTER}');Start-Sleep 2;Mouse;Shot 'a3b-found';$wsh.SendKeys('{ESC}')
Key '^k' 'a4-palette' 2;$wsh.SendKeys('{ESC}');Start-Sleep 1
Key '{F12}' 'a5-sidebar' 2
Key '{F9}' 'a6-menubar' 2
Key '%f' 'a7-filemenu' 2;$wsh.SendKeys('{ESC}')
Key '%v' 'a8-viewmenu' 2;$wsh.SendKeys('{ESC}')
Key '%s' 'a9-settingsmenu' 2;$wsh.SendKeys('{ESC}')
Key '%h' 'a10-helpmenu' 2;$wsh.SendKeys('{ESC}')
Key '^3' 'a11-fitwidth' 2
Key '{F11}' 'a12-fullscreen' 2;$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
