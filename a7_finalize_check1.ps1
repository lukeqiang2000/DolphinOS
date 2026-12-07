$ErrorActionPreference = "Stop"
$src = "D:\dolphinos\iso\alpha7-extract\live-image-amd64.hybrid.iso"
$dst = "D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso"
$versions = "D:\dolphinos\iso\VERSIONS.txt"
$partial = "D:\dolphinos\iso\alpha7.zip"
$partialNew = "D:\dolphinos\iso\alpha7.zip.partial-stopped"
$finalTxt = "D:\dolphinos\iso\alpha7-final.txt"
$resultFile = "D:\dolphinos\iso\alpha7-finalize-result.txt"
$expectedSize = 1853083648
$line = "Alpha 7 = run 44064380731 / 183e97b / 2026-11-17 / 全部自研应用进镜像、登录屏换 dolphin-greeter / D盘存档 D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso / 1853083648 bytes / SHA256 e8ca3d08b280f4467012526e1e671cb2f9af7029b651c4929b4416416114c135"

function Write-Result($lines) {
    $lines | Out-File -FilePath $resultFile -Encoding utf8
}

try {
    Copy-Item -Path $src -Destination $dst -Force
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::AppendAllText($versions, $line + "`r`n", $utf8NoBom)
    if (Test-Path $partial) {
        if (Test-Path $partialNew) { Remove-Item $partialNew -Force }
        Rename-Item -Path $partial -NewName "alpha7.zip.partial-stopped"
    }
    $finalLines = @(
        "match=True",
        "source=用户 gopeed 自行下载 C:\Users\luke\Downloads\dolphinos-amd64-iso (1).zip",
        "iso=D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso",
        "size=1853083648",
        "sha256=e8ca3d08b280f4467012526e1e671cb2f9af7029b651c4929b4416416114c135",
        "checked=2026-11-17"
    )
    $finalLines | Out-File -FilePath $finalTxt -Encoding utf8

    $dstItem = Get-Item $dst
    $lastLine = (Get-Content $versions -Tail 1)
    if ($dstItem.Length -eq $expectedSize -and $lastLine -eq $line) {
        Write-Result @("status=done", "isoSize=$($dstItem.Length)", "versionsLastLine=$lastLine")
    } else {
        Write-Result @("status=verify-failed", "isoSize=$($dstItem.Length)", "expectedSize=$expectedSize", "versionsLastLine=$lastLine", "expectedLine=$line")
    }
} catch {
    Write-Result @("status=error", "error=$($_.Exception.Message)")
}
