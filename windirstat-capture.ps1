$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
$out="$PWD\wd-shots";New-Item -ItemType Directory -Force $out|Out-Null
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
# sample data
$root='C:\Sample';$rnd=New-Object Random 7
$plan=@(@('Videos','holiday-2025.mp4',95),@('Videos','family-party.mp4',60),@('Videos','lecture-01.mkv',48),@('Photos','trip-001.jpg',6),@('Photos','trip-002.jpg',5),@('Photos','trip-003.jpg',7),@('Photos','wedding.jpg',9),@('Music','album-track-01.mp3',9),@('Music','album-track-02.mp3',8),@('Music','podcast.mp3',22),@('Downloads','setup-tool.exe',34),@('Downloads','backup.zip',70),@('Downloads','dataset.iso',120),@('Documents','report-final.pdf',14),@('Documents','thesis.docx',5),@('Documents','budget.xlsx',3),@('Projects','build-output.bin',28),@('Projects','notes.txt',1))
foreach($p in $plan){$d="$root\$($p[0])";New-Item -ItemType Directory -Force $d|Out-Null;$buf=New-Object byte[] ($p[2]*1MB);$rnd.NextBytes($buf);[IO.File]::WriteAllBytes("$d\$($p[1])",$buf)}
Log 'sample ready'
$sh.MinimizeAll();Start-Sleep 2;$p=Start-Process msiexec -ArgumentList '/i',"$PWD\wd-setup.msi" -PassThru;Start-Sleep 12;Mouse;Shot 'w0-first';Dump 'w0-first'
for($i=1;$i -le 5;$i++){ $ok=(Pick 'Next') -or (Pick '&Next >') -or (Pick 'Next >') -or (Pick 'Install') -or (Pick '&Install'); if(!$ok){$wsh.SendKeys('{ENTER}')}; Start-Sleep 6;Mouse;Shot "w$($i+1)-page";Dump "w$($i+1)-page" }
Get-Process | Where-Object {$_.ProcessName -like 'msiexec*' -or $_.ProcessName -like 'WinDirStat*'}|Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 5
$m=Start-Process msiexec -ArgumentList '/i',"$PWD\wd-setup.msi",'/qn','/norestart' -PassThru
if(!$m.WaitForExit(240000)){Log 'install timeout'}else{Log "install exit $($m.ExitCode)"}
$exe=(Get-ChildItem 'C:\Program Files\WinDirStat' -Recurse -Filter 'WinDirStat.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
Log ('exe '+$exe)
$sh.MinimizeAll();Start-Sleep 2;Start-Process $exe;Start-Sleep 12;Mouse;Shot 'a09-start'
$wsh.AppActivate('WinDirStat')|Out-Null;Start-Sleep 1;$wsh.SendKeys('{ESC}');Start-Sleep 2;Mouse;Shot 'a09b-after-esc'
Get-Process WinDirStat* -ErrorAction SilentlyContinue|Stop-Process -Force;Start-Sleep 3
Start-Process $exe -ArgumentList $root;Start-Sleep 30;Mouse;Shot 'a10-scan'
$wsh.AppActivate('WinDirStat')|Out-Null;Start-Sleep 1;$wsh.SendKeys('% x');Start-Sleep 6;Mouse;Shot 'a11-max'
function Key($k,$name,$wait){$wsh.AppActivate('WinDirStat')|Out-Null;Start-Sleep 1;$wsh.SendKeys($k);Start-Sleep $wait;Mouse;Shot $name}
foreach($k in @(@('%f','a13-file-menu'),@('%e','a14-edit-menu'),@('%c','a15-clean-menu'),@('%t','a16-treemap-menu'),@('%o','a17-options-menu'),@('%h','a18-help-menu'))){Key $k[0] $k[1] 2;$wsh.SendKeys('{ESC}');Start-Sleep 1}
Get-Process | Where-Object {$_.ProcessName -like 'WinDirStat*'}|ForEach-Object{Log ("proc "+$_.ProcessName+" "+$_.MainWindowTitle)}
Get-ChildItem $out -Filter *.png | ForEach-Object {[Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName))|Set-Content ($_.FullName+'.b64.txt') -NoNewline}
