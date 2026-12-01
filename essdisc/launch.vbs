Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
d = fso.GetParentFolderName(WScript.ScriptFullName)
m = sh.ExpandEnvironmentStrings("%windir%") & "\sysnative\mshta.exe"
If Not fso.FileExists(m) Then m = "mshta.exe"
sh.Run """" & m & """ """ & d & "\Start.hta""", 1, True
