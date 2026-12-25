class Christmas
{
    static $original = $null
    static $elapsed = 0.0
    static $background = [ConsoleColor]::Black

    static [void] Init([System.Management.Automation.Host.BufferCell[,]]$windowBuffer)
    {
        [Christmas]::original = $windowBuffer.Clone()
        [Christmas]::elapsed = 0.0
        [Christmas]::background = (Get-Host).UI.RawUI.BackgroundColor
    }

    static [void] Term()
    {
        [Christmas]::original = $null
    }

    static [Boolean] Render([System.Management.Automation.Host.BufferCell[,]]$windowBuffer, [Double]$dt, [Double]$speed)
    {
        [Christmas]::elapsed += $dt * $speed
        $width = $windowBuffer.GetUpperBound(1)
        $height = $windowBuffer.GetUpperBound(0)
        $clearedRows = [Math]::Min($height, [Math]::Floor($height * [Christmas]::elapsed / 2.5))

        for ($y = $clearedRows; $y -lt $height; $y++)
        {
            for ($x = 0; $x -lt $width; $x++)
            {
                $windowBuffer[$y, $x] = [Christmas]::original[$y, $x]
            }
        }

        $tree = @('   *   ', '  /o\  ', ' /o*o\ ', '/o*o*o\', '   |   ')
        $treeLeft = [Math]::Floor(($width - 7) / 2)
        $treeTop = $height - $tree.Count
        if ($treeLeft -ge 0 -and $treeTop -ge 0)
        {
            for ($row = 0; $row -lt $tree.Count; $row++)
            {
                $treeY = $treeTop + $row
                if ($treeY -ge $clearedRows) { continue }
                for ($column = 0; $column -lt 7; $column++)
                {
                    $character = $tree[$row][$column]
                    if ($character -eq ' ') { continue }
                    $color = [ConsoleColor]::Green
                    if ($character -eq 'o') { $color = [ConsoleColor]::Red }
                    if ($character -eq '*') { $color = [ConsoleColor]::Yellow }
                    if ($character -eq '|') { $color = [ConsoleColor]::DarkYellow }
                    $windowBuffer[$treeY, ($treeLeft + $column)] = [System.Management.Automation.Host.BufferCell]::new($character, $color, [Christmas]::background, [System.Management.Automation.Host.BufferCellType]::Complete)
                }
            }
        }

        if ($clearedRows -gt 0 -and $width -gt 0)
        {
            $step = [Math]::Floor([Christmas]::elapsed * 5)
            for ($flake = 0; $flake -lt [Math]::Max(1, [Math]::Floor($width / 5)); $flake++)
            {
                $x = ($flake * 13 + [Math]::Floor($step / 4)) % $width
                $y = ($flake * 7 + $step) % $clearedRows
                $windowBuffer[$y, $x] = [System.Management.Automation.Host.BufferCell]::new('*', [ConsoleColor]::White, [Christmas]::background, [System.Management.Automation.Host.BufferCellType]::Complete)
            }
        }

        return ([Christmas]::elapsed -ge 3.5)
    }
}
