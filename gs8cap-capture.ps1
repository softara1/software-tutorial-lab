$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\gs8-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Stop-Process -Name msedge,msedgewebview2 -Force -ErrorAction SilentlyContinue;Start-Sleep 1;Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}

$url='https://github.com/greenshot/greenshot/releases/download/v1.3.328/Greenshot-INSTALLER-1.3.328-RELEASE.exe'
for($t=1;$t -le 4;$t++){ & curl.exe -L -s --retry 3 -o "$PWD\gs-setup.exe" $url; if((Get-Item "$PWD\gs-setup.exe" -ErrorAction SilentlyContinue).Length -gt 1000000){break}; Start-Sleep 5 }
Log ('size '+(Get-Item "$PWD\gs-setup.exe").Length)
function Sel($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like $name){$e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select();return $true}}catch{}};return $false}
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process "$PWD\gs-setup.exe" -ArgumentList '/LANG=en' -PassThru;Start-Sleep 10;Mouse;Shot 'i0';Dump 'i0'
$k=1
foreach($n in 1..9){
 $a=Sel '*I accept the agreement*';if($a){Log "accept $a";Start-Sleep 1}
 $ok=Pick 'Install for me only*';if(!$ok){$ok=Pick 'Install'};if(!$ok){$ok=Pick 'Next*'};Log "step $n click $ok"
 Start-Sleep 5;Mouse;Shot ("i$n");Dump ("i$n")
 if(!$ok){break}
}
Start-Sleep 25;Mouse;Shot 'k0-after-install';Dump 'k0-after-install'
$null=Pick 'Finish';Start-Sleep 6;Mouse;Shot 'k1-finished';Dump 'k1-finished'
Get-Process | ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
$exe=(Get-ChildItem "$env:LOCALAPPDATA\Programs\Greenshot","$env:LOCALAPPDATA\Greenshot","C:\Program Files\Greenshot","C:\Program Files (x86)\Greenshot" -Recurse -Filter 'Greenshot.exe' -ErrorAction SilentlyContinue|Select-Object -First 1).FullName;Log "exe $exe"
if(!(Get-Process Greenshot -ErrorAction SilentlyContinue)){Start-Process $exe;Start-Sleep 6}
$sh.MinimizeAll();Start-Sleep 2;Mouse;Shot 'a0-desktop';Dump 'a0-desktop'
$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq 'System Properties'){$e.GetCurrentPattern([Windows.Automation.WindowPattern]::Pattern).Close()}}catch{}};Start-Sleep 2
Start-Process $exe -ArgumentList ('/openfile "'+(Join-Path $out 'a0-desktop.png')+'"');Start-Sleep 10;Mouse;Shot 'a1-editor';Dump 'a1-editor';$ok=Pick 'Open in image editor*';if(!$ok){$wsh.SendKeys('{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{ENTER}')};Log "editor $ok";Start-Sleep 8;Mouse;Shot 'a1b-editor2';Dump 'a1b-editor2'
$wsh.SendKeys('%f');Start-Sleep 2;Mouse;Shot 'a2-filemenu';Dump 'a2-filemenu';$wsh.SendKeys('{ESC}')
$wsh.SendKeys('%e');Start-Sleep 2;Mouse;Shot 'a3-editmenu';Dump 'a3-editmenu';$wsh.SendKeys('{ESC}')
$wsh.SendKeys('%o');Start-Sleep 2;Mouse;Shot 'a4-objectmenu';Dump 'a4-objectmenu';$wsh.SendKeys('{ESC}')
$wsh.SendKeys('%h');Start-Sleep 2;Mouse;Shot 'a5-helpmenu';Dump 'a5-helpmenu';$wsh.SendKeys('{ESC}')
Get-ChildItem $out -Filter *.png | ForEach-Object {$b=[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName));$k=0;for($o=0;$o -lt $b.Length;$o+=600000){$l=[Math]::Min(600000,$b.Length-$o);Set-Content ($_.FullName+'.b64.p'+$k+'.txt') $b.Substring($o,$l) -NoNewline;$k++}}
