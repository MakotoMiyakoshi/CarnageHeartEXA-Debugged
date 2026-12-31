param(
    [Parameter(Mandatory)][string]$TungstenFrame,
    [Parameter(Mandatory)][string]$ArgonFrame
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function Measure-Trail([string]$Path, [int]$FirstRow, [int]$LastRow, [string]$Weapon) {
    $resolved = (Resolve-Path -LiteralPath $Path).Path
    $bitmap = [Drawing.Bitmap]::new($resolved)
    try {
        if ($bitmap.Width -ne 1440 -or $bitmap.Height -ne 816) {
            throw 'This observation uses native 1440 x 816 frames'
        }
        $points = @(
            for ($y = $FirstRow; $y -le $LastRow; $y++) {
                $pixels = @(
                    for ($x = 1309; $x -le 1339; $x++) {
                        $c = $bitmap.GetPixel($x, $y)
                        if (($Weapon -eq 'tungsten' -and $c.R -ge 225 -and $c.R -gt $c.B + 20) -or
                            ($Weapon -eq 'argon' -and $c.G -ge 225 -and $c.G -gt $c.R + 10)) {
                            $x
                        }
                    }
                )
                if ($pixels.Count) {
                    [pscustomobject]@{X = ($pixels | Measure-Object -Average).Average; Y = $y}
                }
            }
        )
        if ($points.Count -lt 10) { throw "Insufficient trace pixels for $Weapon" }
        $meanX = ($points.X | Measure-Object -Average).Average
        $meanY = ($points.Y | Measure-Object -Average).Average
        $numerator = 0.0
        $denominator = 0.0
        foreach ($point in $points) {
            $dy = $point.Y - $meanY
            $numerator += $dy * ($point.X - $meanX)
            $denominator += $dy * $dy
        }
        [ordered]@{
            weapon = $Weapon
            image_sha256 = (Get-FileHash -LiteralPath $resolved).Hash.ToLowerInvariant()
            sampled_rows = $points.Count
            projected_angle_from_vertical_deg = [Math]::Round(
                [Math]::Atan($numerator / $denominator) * 180.0 / [Math]::PI, 3)
        }
    } finally {
        $bitmap.Dispose()
    }
}
$output = Join-Path (Split-Path $PSScriptRoot -Parent) 'p0200_measure_projected_trails'
$null = New-Item -ItemType Directory -Path $output -Force
$resultFile = Join-Path $output 'projected-trails.json'
if (Test-Path -LiteralPath $resultFile) { Remove-Item -LiteralPath $resultFile }
$result = [ordered]@{
    aim_command_deg = 76
    coordinate_system = 'Screen pixels; positive angle tilts left from screen vertical'
    tungsten = Measure-Trail $TungstenFrame 388 417 'tungsten'
    argon = Measure-Trail $ArgonFrame 343 416 'argon'
}
$result | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $resultFile -Encoding utf8
