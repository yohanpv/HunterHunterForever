$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$references = @()
foreach ($file in Get-ChildItem -LiteralPath $root -File -Include '*.lua','*.xml','*.toc') {
    $text = [IO.File]::ReadAllText($file.FullName)
    foreach ($match in [regex]::Matches($text, 'Interface\\(?:\\)?AddOns\\(?:\\)?HunterHunterForever\\(?:\\)?([^"\r\n<]+)')) {
        $relative = $match.Groups[1].Value.Replace('\\','\')
        if ($relative -notmatch '\.[a-z0-9]+$') { $relative += '.tga' }
        $references += $relative
    }
}
$references = @($references | Sort-Object -Unique)
foreach ($relative in $references) {
    $path = Join-Path $root $relative
    if (-not (Test-Path -LiteralPath $path)) { throw "Missing media: $relative" }
    if ([IO.Path]::GetExtension($path) -eq '.tga') {
        $bytes = [IO.File]::ReadAllBytes($path)
        if ($bytes.Length -lt 18 -or $bytes[2] -ne 2 -or $bytes[16] -ne 32) { throw "Unsupported TGA: $relative" }
        $width = $bytes[12] + (256 * $bytes[13])
        $height = $bytes[14] + (256 * $bytes[15])
        if (($width -band ($width - 1)) -ne 0 -or ($height -band ($height - 1)) -ne 0) {
            throw "Non-power-of-two media: $relative ($width x $height)"
        }
    }
}
"TestForeverMedia: PASS ($($references.Count) referenced files)"
