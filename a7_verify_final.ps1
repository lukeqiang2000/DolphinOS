$versions = "D:\dolphinos\iso\VERSIONS.txt"
$lineFile = "C:\Users\luke\Desktop\files\muse_tools\a7_versions_line.txt"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$expectedLine = ([System.IO.File]::ReadAllText($lineFile, $utf8)).Trim()
$lastLine = ([System.IO.File]::ReadAllText($versions, $utf8) -split "`r`n" | Where-Object { $_ -ne "" } | Select-Object -Last 1)
Write-Output "LASTLINE-EQUALS-EXPECTED: $($lastLine -eq $expectedLine)"
Write-Output "LASTLINE-LENGTH: $($lastLine.Length) EXPECTED-LENGTH: $($expectedLine.Length)"
Get-ChildItem D:\dolphinos\iso | Select-Object Name, Length | Format-List
Get-Content D:\dolphinos\iso\alpha7-final.txt
