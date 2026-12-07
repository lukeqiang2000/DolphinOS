$ErrorActionPreference = "Stop"
$versions = "D:\dolphinos\iso\VERSIONS.txt"
$lineFile = "C:\Users\luke\Desktop\files\muse_tools\a7_versions_line.txt"
$finalContentFile = "C:\Users\luke\Desktop\files\muse_tools\a7_final_content.txt"
$finalTxt = "D:\dolphinos\iso\alpha7-final.txt"
$dst = "D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso"
$resultFile = "D:\dolphinos\iso\alpha7-finalize-result.txt"
$expectedSize = 1853083648
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-Result($lines) {
    $lines | Out-File -FilePath $resultFile -Encoding utf8
}

try {
    $expectedLine = ([System.IO.File]::ReadAllText($lineFile, $utf8)).Trim()
    $allText = [System.IO.File]::ReadAllText($versions, $utf8)
    $lines = $allText -split "`r`n" | Where-Object { $_ -ne "" }
    $kept = @()
    foreach ($l in $lines) {
        if ($l.StartsWith("Alpha 7 = run 44064380731")) { continue }
        $kept += $l
    }
    $newText = ($kept -join "`r`n") + "`r`n" + $expectedLine + "`r`n"
    [System.IO.File]::WriteAllText($versions, $newText, $utf8)

    $finalText = [System.IO.File]::ReadAllText($finalContentFile, $utf8)
    [System.IO.File]::WriteAllText($finalTxt, $finalText, $utf8)

    $dstItem = Get-Item $dst
    $lastLine = ([System.IO.File]::ReadAllText($versions, $utf8) -split "`r`n" | Where-Object { $_ -ne "" } | Select-Object -Last 1)
    if ($dstItem.Length -eq $expectedSize -and $lastLine -eq $expectedLine) {
        Write-Result @("status=done", "isoSize=$($dstItem.Length)", "versionsLastLine=$lastLine")
    } else {
        Write-Result @("status=verify-failed", "isoSize=$($dstItem.Length)", "expectedSize=$expectedSize", "versionsLastLine=$lastLine", "expectedLine=$expectedLine")
    }
} catch {
    Write-Result @("status=error", "error=$($_.Exception.Message)")
}
