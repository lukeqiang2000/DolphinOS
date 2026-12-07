$logPath = "C:\Users\luke\Desktop\files\muse_tools\SSH_LOG.txt"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$line = "[$ts] Muse (a7-finalize-check #1): DolphinOS Alpha 7 ISO verified (size 1853083648, SHA256 match) from user gopeed download, copied to D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso, VERSIONS.txt appended, D:\dolphinos\iso\alpha7.zip renamed to alpha7.zip.partial-stopped, alpha7-final.txt written.`r`n"
[System.IO.File]::AppendAllText($logPath, $line, $utf8)
Write-Output LOGGED
