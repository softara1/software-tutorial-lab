$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\sc2-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}


$url='https://github.com/mltframework/shotcut/releases/download/v26.11.15/shotcut-win64-26.11.15.exe'
Invoke-WebRequest $url -OutFile "$PWD\sc2-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\sc2-setup.exe").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\sc2-setup.exe" -PassThru;Start-Sleep 12;Mouse;Shot 'i0-start';Dump 'i0-start'
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}
$ok=Pick 'Install for all users*';Log "mode $ok";Start-Sleep 6;Mouse;Shot 'i1-license';Dump 'i1-license'
$r=Sel 'I accept the agreement';Log "accept $r";Start-Sleep 2;Mouse;Shot 'i2-accepted';Dump 'i2-accepted'
foreach($n in 'i3','i4','i5','i6'){$ok=Pick 'Install';if(!$ok){$ok=Pick 'Next*'};Log "$n click $ok";Start-Sleep 4;Mouse;Shot $n;Dump $n}
Start-Sleep 60;Mouse;Shot 'k0-after-install';Dump 'k0-after-install'
$null=Pick 'Next*';Start-Sleep 3;Mouse;Shot 'k1-next';Dump 'k1-next'
$null=Pick 'Finish';Start-Sleep 5;Mouse;Shot 'k2-finished'
Get-Process shotcut* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 2
Get-Process | ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
$exe=(Get-ChildItem "C:\Program Files\Shotcut","$env:LOCALAPPDATA\Programs\Shotcut" -Recurse -Filter 'shotcut.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe $exe"
$ff=Join-Path (Split-Path $exe) 'ffmpeg.exe';Log "ff $ff"
$vid="$env:USERPROFILE\Videos\sample.mp4";New-Item -ItemType Directory -Force (Split-Path $vid)|Out-Null
& $ff -y -f lavfi -i testsrc2=size=1280x720:rate=30 -f lavfi -i sine=frequency=440 -t 12 -pix_fmt yuv420p $vid 2>&1|Out-Null;Log ('vid '+(Test-Path $vid))
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe;Start-Sleep 15;$wsh.AppActivate('Shotcut')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 4;Mouse;Shot 'a0-home';Dump 'a0-home'
Get-Process shotcut* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 2
Start-Process $exe -ArgumentList $vid;Start-Sleep 15;$wsh.AppActivate('Shotcut')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 4;Mouse;Shot 'a1-opened';Dump 'a1-opened'
$wsh.SendKeys('{SPACE}');Start-Sleep 3;Mouse;Shot 'a2-playing';Dump 'a2-playing'
$wsh.SendKeys('{SPACE}');Start-Sleep 1
$null=Pick 'Export*';Start-Sleep 4;Mouse;Shot 'a3-export';Dump 'a3-export'
$null=Pick 'Properties*';Start-Sleep 3;Mouse;Shot 'a4-props';Dump 'a4-props'
$null=Pick 'Playlist*';Start-Sleep 3;Mouse;Shot 'a5-playlist';Dump 'a5-playlist'
$null=Pick 'Filters*';Start-Sleep 3;Mouse;Shot 'a6-filters';Dump 'a6-filters'
$null=Pick 'Timeline*';Start-Sleep 3;Mouse;Shot 'a7-timeline';Dump 'a7-timeline'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
