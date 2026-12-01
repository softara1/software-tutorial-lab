$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\pz2-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}

$url='https://github.com/peazip/PeaZip/releases/download/11.4.0/peazip-11.4.0.WIN64.exe'
Invoke-WebRequest $url -OutFile "$PWD\pz-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\pz-setup.exe").Length)
$d="$env:USERPROFILE\Documents\Project";New-Item -ItemType Directory -Force $d|Out-Null
1..4|ForEach-Object{Set-Content "$d\Notes-$_.txt" ("Sample notes file $_ "*200)}
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\pz-setup.exe" -PassThru;Start-Sleep 10;Mouse;Shot 'i0-start';Dump 'i0-start'
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}
$r=Sel 'I accept the agreement';Log "accept $r";Start-Sleep 2;Mouse;Shot 'i1-accepted';Dump 'i1-accepted'
foreach($n in 'i2','i3','i4','i5'){$ok=Pick 'Install';if(!$ok){$ok=Pick 'Next >'};Log "$n click $ok";Start-Sleep 4;Mouse;Shot $n;Dump $n}
Start-Sleep 40;Mouse;Shot 'k0-after-install';Dump 'k0-after-install'
$null=Pick 'Finish';Start-Sleep 5;Mouse;Shot 'k1-finished';Get-Process peazip* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 2
Get-Process | ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
$exe=(Get-ChildItem "C:\Program Files\PeaZip","C:\Program Files (x86)\PeaZip","$env:LOCALAPPDATA\Programs\PeaZip" -Recurse -Filter 'peazip.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe $exe"
Get-Process peazip -ErrorAction SilentlyContinue|Stop-Process -Force
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe -ArgumentList $d;Start-Sleep 10;$wsh.AppActivate('PeaZip')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 3;Mouse;Shot 'a0-home';Dump 'a0-home'
$wsh.SendKeys('^a');Start-Sleep 2;Mouse;Shot 'a1-selected';Dump 'a1-selected'
$null=Pick 'Add*';Start-Sleep 5;Mouse;Shot 'a2-add';Dump 'a2-add'
$wsh.SendKeys('{ESC}');Start-Sleep 2;Mouse;Shot 'a3-after-esc';Dump 'a3-after-esc'
$wsh.AppActivate('PeaZip')|Out-Null;$wsh.SendKeys('%f');Start-Sleep 2;Mouse;Shot 'a4-filemenu';Dump 'a4-filemenu';$wsh.SendKeys('{ESC}')
$wsh.AppActivate('PeaZip')|Out-Null;$wsh.SendKeys('%o');Start-Sleep 2;Mouse;Shot 'a5-optmenu';Dump 'a5-optmenu';$wsh.SendKeys('{ESC}')
$wsh.AppActivate('PeaZip')|Out-Null;$wsh.SendKeys('%h');Start-Sleep 2;Mouse;Shot 'a6-helpmenu';Dump 'a6-helpmenu';$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
