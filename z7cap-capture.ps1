$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\z7-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}

function K7($k,$name,$wait,$t){$wsh.AppActivate($t)|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name;Dump $name}
$url='https://github.com/ip7z/7zip/releases/download/26.06/7z2606-x64.exe'
Invoke-WebRequest $url -OutFile "$PWD\7z-setup.exe" -UseBasicParsing
Log ('size '+(Get-Item "$PWD\7z-setup.exe").Length)
$d="$env:USERPROFILE\Documents\Project";New-Item -ItemType Directory -Force $d|Out-Null
1..4|ForEach-Object{Set-Content "$d\Notes-$_.txt" ("Sample notes file $_ "*200)}
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\7z-setup.exe" -PassThru;Start-Sleep 8;Mouse;Shot 'i0-start';Dump 'i0-start'
$ok=Pick '*Install*';Log "install $ok";if(!$ok){$wsh.SendKeys('{ENTER}')};Start-Sleep 12;Mouse;Shot 'i1-done';Dump 'i1-done'
$null=Pick '*Close*';Start-Sleep 3
$fm="C:\Program Files\7-Zip\7zFM.exe";$z="C:\Program Files\7-Zip\7z.exe";Log "fm $(Test-Path $fm)"
$sh.MinimizeAll();Start-Sleep 2;Start-Process $fm -ArgumentList $d;Start-Sleep 6;$wsh.AppActivate('7-Zip')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 3;Mouse;Shot 'a0-fm';Dump 'a0-fm'
K7 '^a' 'a1-selected' 2 '7-Zip'
$null=Pick 'Add';Start-Sleep 4;Mouse;Shot 'a2-adddialog';Dump 'a2-adddialog'
$wsh.SendKeys('{ENTER}');Start-Sleep 5;Mouse;Shot 'a3-after-add';Dump 'a3-after-add'
& $z a "$d\..\Project.zip" "$d\*" | Out-Null
Get-Process 7zFM -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 2
Start-Process $fm -ArgumentList "$d\..\Project.zip";Start-Sleep 6;$wsh.AppActivate('7-Zip')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 3;Mouse;Shot 'a4-zip-open';Dump 'a4-zip-open'
K7 '^a' 'a5-zip-selected' 2 '7-Zip'
$null=Pick 'Extract';Start-Sleep 4;Mouse;Shot 'a6-extractdialog';Dump 'a6-extractdialog'
$wsh.SendKeys('{ESC}');Start-Sleep 2
K7 '%f' 'a7-filemenu' 2 '7-Zip';$wsh.SendKeys('{ESC}')
K7 '%t' 'a8-toolsmenu' 2 '7-Zip';$wsh.SendKeys('{ENTER}');Start-Sleep 4;Mouse;Shot 'a9-options';Dump 'a9-options';$wsh.SendKeys('{ESC}')
K7 '%h' 'a10-helpmenu' 2 '7-Zip';$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
