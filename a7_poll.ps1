$resultFile = "D:\dolphinos\iso\alpha7-finalize-result.txt"
$dst = "D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso"
if (Test-Path $resultFile) {
    Get-Content $resultFile
} else {
    $f = Get-Item $dst -ErrorAction SilentlyContinue
    if ($f) {
        Write-Output "COPYING:$($f.Length)"
    } else {
        Write-Output "NOT-STARTED"
    }
}
