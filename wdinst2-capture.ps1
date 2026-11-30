$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\wj-shots";New-Item -ItemType Directory -Force $out|Out-Null
$wsh=New-Object -ComObject WScript.Shell
$sh=New-Object -ComObject Shell.Application;$sh.MinimizeAll()
function Shot($n){Start-Sleep 2;$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$bmp=New-Object Drawing.Bitmap $b.Width,$b.Height;$g=[Drawing.Graphics]::FromImage($bmp);$g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size);$bmp.Save("$out\$n.png");$g.Dispose();$bmp.Dispose()}
function Dump($n){$root=[Windows.Automation.AutomationElement]::RootElement;$all=$root.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);$lines=foreach($el in $all){try{$r=$el.Current.BoundingRectangle;if($r.Width -gt 0){"$($el.Current.ControlType.ProgrammaticName)|$($el.Current.Name)|$r"}}catch{}};$lines|Set-Content "$out\$n.txt"}
function Log($m){Add-Content "$out\log.txt" "$(Get-Date -Format s) $m"}
function Mouse(){[System.Windows.Forms.Cursor]::Position=New-Object Drawing.Point(1000,740)}
function Pick($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -eq $name){$e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke();return $true}}catch{}};return $false}
$url='https://github.com/windirstat/windirstat/releases/download/release/v2.9.3/WinDirStat-x64.msi'
try{Invoke-WebRequest $url -OutFile "$PWD\wd-setup.msi" -UseBasicParsing}catch{Log ('dl fail '+$_)}
Log ('size '+(Get-Item "$PWD\wd-setup.msi").Length)
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process msiexec -ArgumentList '/i',"$PWD\wd-setup.msi" -PassThru;Start-Sleep 12;Mouse;Shot 'i0-welcome'
function Toggle($name){$all=[Windows.Automation.AutomationElement]::RootElement.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition);foreach($e in $all){try{if($e.Current.Name -like "*$name*"){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle();return $true}}catch{}};return $false}
$null=Pick 'Next';Start-Sleep 5;Mouse;Shot 'i1-license'
$t=Toggle 'accept the terms';Log "toggle $t";Start-Sleep 2;Mouse;Shot 'i2-accepted'
$null=Pick 'Next';Start-Sleep 5;Mouse;Shot 'j3-folder'
$null=Pick 'Next';Start-Sleep 5;Mouse;Shot 'j4-options'
$null=Pick 'Next';Start-Sleep 5;Mouse;Shot 'j5-ready';Dump 'j5-ready'
$null=Pick 'Install';Start-Sleep 30;Mouse;Shot 'j6-after-install';Dump 'j6-after-install'
$null=Pick 'Finish';Start-Sleep 4;Mouse;Shot 'j7-end'
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
