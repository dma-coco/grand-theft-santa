# Genere snow_tables.s : tables precalculees pour la neige (ecran HIRES 240x200)
# Usage : powershell -File tools\gen_snow_tables.ps1
param([int]$Flakes = 40, [int]$Seed = 1225)

$rnd = New-Object System.Random $Seed
$out = New-Object System.Text.StringBuilder
function Emit($label, $values) {
    [void]$out.AppendLine($label)
    for ($i = 0; $i -lt $values.Count; $i += 16) {
        $chunk = $values[$i..([Math]::Min($i + 15, $values.Count - 1))] | ForEach-Object { '${0:X2}' -f ($_ -band 255) }
        [void]$out.AppendLine("`t.byt " + ($chunk -join ','))
    }
}

[void]$out.AppendLine("; Fichier genere par tools\gen_snow_tables.ps1 - ne pas modifier a la main")
[void]$out.AppendLine("`t.text")
[void]$out.AppendLine("#define SNOW_COUNT $Flakes")

# Adresse de debut de chaque ligne HIRES
$lines = 0..199 | ForEach-Object { 0xA000 + 40 * $_ }
Emit "SnowLineLo" ($lines | ForEach-Object { $_ -band 255 })
Emit "SnowLineHi" ($lines | ForEach-Object { $_ -shr 8 })

# Pour chaque x (0..239) : colonne d'octet et masque du flocon (2 pixels, bit 5 = pixel de gauche)
$masks = 0x30, 0x18, 0x0C, 0x06, 0x03, 0x01
Emit "SnowColTab"  (0..239 | ForEach-Object { [Math]::Floor($_ / 6) })
Emit "SnowMaskTab" (0..239 | ForEach-Object { $masks[$_ % 6] })

# Balancement lateral : derivee d'un sinus d'amplitude 3 pixels sur 64 frames
$off = 0..64 | ForEach-Object { [Math]::Round(3 * [Math]::Sin(2 * [Math]::PI * $_ / 64)) }
Emit "SnowDxTab" (0..63 | ForEach-Object { $off[$_ + 1] - $off[$_] })

# Etat initial des flocons
$fx = @(); $fy = @(); $sf = @(); $si = @(); $wb = @()
for ($i = 0; $i -lt $Flakes; $i++) {
    $fx += $rnd.Next(6, 240)
    $fy += $rnd.Next(0, 140)          # au-dessus du sol (ligne 198)
    $speed = $rnd.Next(96, 400)          # en 1/256 de pixel par frame (0,4 a 1,6 px)
    $sf += $speed % 256
    $si += [Math]::Floor($speed / 256)
    $wb += $rnd.Next(0, 64)
}
Emit "SnowX"         $fx
Emit "SnowY"         $fy
Emit "SnowSpeedFrac" $sf
Emit "SnowSpeedInt"  $si
Emit "SnowWobble"    $wb
Emit "SnowYFrac"     (@(0) * $Flakes)

# Sol de la neige : ligne ou s'arrete un flocon pour chaque x (241 = x+1 pour le 2e pixel)
[void]$out.AppendLine("SnowGround")
[void]$out.AppendLine("`t.dsb 241,198")

$dest = Join-Path $PSScriptRoot "..\snow_tables.s"
[IO.File]::WriteAllText($dest, $out.ToString().Replace("`r`n", "`n"))
"snow_tables.s : $Flakes flocons"
