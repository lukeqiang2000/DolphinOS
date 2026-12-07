# DolphinOS Alpha 7 ISO download v2: re-reads the signed URL file every round
# (the VM side refreshes a7url.txt before each SAS expiry), resumes with -C -.
$zip = 'D:\dolphinos\iso\alpha7.zip'
$expected = 1841015569
$status = 'D:\dolphinos\iso\alpha7-status2.txt'
"download2 start $(Get-Date -Format o)" | Out-File $status
for ($i = 0; $i -lt 300; $i++) {
    $url = (Get-Content 'C:\Users\luke\Desktop\files\dolphinos\a7url.txt' -Raw).Trim()
    & cmd.exe /c "curl.exe -L -C - -o `"$zip`" `"$url`" >> D:\dolphinos\iso\alpha7-curl2.log 2>&1"
    if (Test-Path $zip) {
        $len = (Get-Item $zip).Length
        "round $i zip_length=$len $(Get-Date -Format o)" | Out-File $status -Append
        if ($len -eq $expected) { break }
    }
    Start-Sleep -Seconds 3
}
$len = 0
if (Test-Path $zip) { $len = (Get-Item $zip).Length }
"zip_final_length=$len expected=$expected $(Get-Date -Format o)" | Out-File $status -Append
if ($len -eq $expected) {
    Expand-Archive -Path $zip -DestinationPath 'D:\dolphinos\iso\alpha7-extract' -Force
    Get-ChildItem 'D:\dolphinos\iso\alpha7-extract' | ForEach-Object { "$($_.Name) $($_.Length)" } | Out-File 'D:\dolphinos\iso\alpha7-extract.txt'
    "extract done $(Get-Date -Format o)" | Out-File $status -Append
}
"all done $(Get-Date -Format o)" | Out-File $status -Append
