# DolphinOS Alpha 7 finalize watcher (PC side, runs as scheduled task).
# Waits for a7_download2.ps1 to finish extracting, then places the ISO at
# its versioned D-drive path, verifies size + SHA256, appends VERSIONS.txt
# and an SSH_LOG line. Polls every 60s for up to ~48h.
$statusFile = 'D:\dolphinos\iso\alpha7-status2.txt'
$srcIso = 'D:\dolphinos\iso\alpha7-extract\live-image-amd64.hybrid.iso'
$dstIso = 'D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso'
$finalFile = 'D:\dolphinos\iso\alpha7-final.txt'
$expectedSize = 1853083648
$expectedHash = 'E8CA3D08B280F4467012526E1E671CB2F9AF7029B651C4929B4416416114C135'
for ($i = 0; $i -lt 2880; $i++) {
    if ((Test-Path $statusFile) -and (Select-String -Path $statusFile -Pattern 'extract done' -Quiet) -and (Test-Path $srcIso)) {
        Copy-Item $srcIso $dstIso -Force
        $len = (Get-Item $dstIso).Length
        $hash = (Get-FileHash $dstIso -Algorithm SHA256).Hash
        $match = ($len -eq $expectedSize) -and ($hash -eq $expectedHash)
        "iso=$dstIso size=$len expected_size=$expectedSize sha256=$hash expected_sha256=$expectedHash match=$match time=$(Get-Date -Format o)" | Out-File $finalFile
        if ($match) {
            $line = "Alpha 7 = run 44064380731 / 183e97b / 2026-11-17 / self-developed apps packaged (9 dolphin-* binaries in image, greetd uses dolphin-greeter, labwc config + blue fallback) / D drive archive D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso / 1853083648 bytes / SHA256 E8CA3D08B280F4467012526E1E671CB2F9AF7029B651C4929B4416416114C135"
            [IO.File]::AppendAllText('D:\dolphinos\iso\VERSIONS.txt', $line + "`r`n", (New-Object System.Text.UTF8Encoding $false))
            [IO.File]::AppendAllText('C:\Users\luke\Desktop\files\muse_tools\SSH_LOG.txt', "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] Muse (scheduled finalize): DolphinOS Alpha 7 ISO placed at D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso (1853083648 bytes, SHA256 verified), VERSIONS.txt appended.`r`n", (New-Object System.Text.UTF8Encoding $false))
        }
        break
    }
    Start-Sleep -Seconds 60
}
"finalize watcher exit $(Get-Date -Format o)" | Out-File 'D:\dolphinos\iso\alpha7-finalize-exit.txt'
