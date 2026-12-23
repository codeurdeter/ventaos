$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$parts = @(Get-ChildItem -File 'VantaOS.iso.part-*' | Sort-Object Name)
if ($parts.Count -eq 0) { throw 'No ISO parts found' }
$out = [IO.File]::Open((Join-Path $PWD 'VantaOS.iso'), [IO.FileMode]::Create)
try { foreach ($part in $parts) { $s = $part.OpenRead(); try { $s.CopyTo($out) } finally { $s.Dispose() } } } finally { $out.Dispose() }
$expected = (Get-Content SHA256SUMS -Raw).Trim().Split(' ')[0]
$actual = (Get-FileHash VantaOS.iso -Algorithm SHA256).Hash
if ($actual -ne $expected) { throw 'SHA256 mismatch: missing or corrupted parts' }
Write-Host 'ISO SHA256 verified.'
