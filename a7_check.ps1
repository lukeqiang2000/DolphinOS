$ErrorActionPreference = "Stop"
$zip = "C:\Users\luke\Downloads\dolphinos-amd64-iso (1).zip"
$dest = "D:\dolphinos\iso\alpha7-extract"
$resultFile = "D:\dolphinos\iso\alpha7-check-result.txt"
$expectedSize = 1853083648
$expectedHash = "e8ca3d08b280f4467012526e1e671cb2f9af7029b651c4929b4416416114c135"

function Write-Result($lines) {
    $lines | Out-File -FilePath $resultFile -Encoding utf8
}

try {
    Expand-Archive -Path $zip -DestinationPath $dest -Force
} catch {
    Write-Result @("status=extract-failed", "error=$($_.Exception.Message)")
    exit 0
}

$iso = Get-ChildItem -Path $dest -Recurse -File | Where-Object { $_.Extension -eq ".iso" } | Select-Object -First 1
if ($null -eq $iso) {
    Write-Result @("status=no-iso-found", "error=No .iso file found under $dest")
    exit 0
}

$size = $iso.Length
if ($size -ne $expectedSize) {
    Write-Result @("status=size-mismatch", "isoName=$($iso.Name)", "isoSize=$size", "expectedSize=$expectedSize")
    exit 0
}

$hashOut = certutil -hashfile $iso.FullName SHA256
$hashLine = ($hashOut | Where-Object { $_ -match "^[0-9a-fA-F]{64}$" } | Select-Object -First 1)
$hash = $hashLine.Trim().ToLower()
if ($hash -eq $expectedHash) {
    Write-Result @("status=match", "isoName=$($iso.Name)", "isoSize=$size", "sha256=$hash")
} else {
    Write-Result @("status=hash-mismatch", "isoName=$($iso.Name)", "isoSize=$size", "sha256=$hash", "expectedSha256=$expectedHash")
}
