class Christmas
{
    static $original = $null
    static $elapsed = 0.0
    static $background = [ConsoleColor]::Black
    static $flakes = $null
    static $remaining = 0
    static $clearedAt = -1.0
    static $treeCells = $null

    static [void] Init([System.Management.Automation.Host.BufferCell[,]]$windowBuffer)
    {
        [Christmas]::original = $windowBuffer.Clone()
        [Christmas]::elapsed = 0.0
        [Christmas]::clearedAt = -1.0
        [Christmas]::remaining = 0
        [Christmas]::background = (Get-Host).UI.RawUI.BackgroundColor
        $width = $windowBuffer.GetUpperBound(1)
        $height = $windowBuffer.GetUpperBound(0)
        [Christmas]::treeCells = [Christmas]::CreateTree($width, $height)
        for ($y = 0; $y -lt $height; $y++)
        {
            for ($x = 0; $x -lt $width; $x++)
            {
                $cell = $windowBuffer[$y, $x]
                if ($cell.Character -ne ' ' -or $cell.BackgroundColor -ne [Christmas]::background -or $cell.BufferCellType -ne [System.Management.Automation.Host.BufferCellType]::Complete)
                {
                    [Christmas]::remaining++
                }
            }
        }

        $random = [Random]::new()
        [Christmas]::flakes = @(
            for ($x = 0; $x -lt $width; $x += 2)
            {
                [pscustomobject]@{
                    X = $x
                    Y = $random.NextDouble() * [Math]::Max(1, $height)
                    Speed = [Math]::Max(5.0, $height / (1.7 + $random.NextDouble() * 0.6))
                    Character = if ($random.NextDouble() -lt 0.35) { '.' } else { '*' }
                }
            }
        )
    }

    static [void] Term()
    {
        [Christmas]::original = $null
        [Christmas]::flakes = $null
        [Christmas]::treeCells = $null
    }

    static [object] PixelColor([char]$pixel)
    {
        switch ($pixel)
        {
            'g' { return [ConsoleColor]::DarkGreen }
            'G' { return [ConsoleColor]::Green }
            'R' { return [ConsoleColor]::Red }
            'Y' { return [ConsoleColor]::Yellow }
            'B' { return [ConsoleColor]::Cyan }
            'T' { return [ConsoleColor]::DarkYellow }
            default { return $null }
        }
        return $null
    }

    static [object[]] CreateTree([int]$width, [int]$height)
    {
        $star = @(
            '  Y  ',
            'YYYYY',
            ' YYY ',
            ' YYY ',
            ' Y Y ',
            'Y   Y'
        )
        $pixels = @($star | ForEach-Object { $_.PadLeft(12).PadRight(19) }) + @(
            '         G         ',
            '        GgG        ',
            '       GgRgG       ',
            '      GgGgGgG      ',
            '      gGgYgGg      ',
            '     GgGgGgGgG     ',
            '    GgBgGgGgRgG    ',
            '    gGgGgYgGgGg    ',
            '   GgGgGgGgGgGgG   ',
            '  GgRgGgBgGgGgGgG  ',
            '  gGgGgGgGgYgGgGg  ',
            ' GgGgYgGgGgGgRgGgG ',
            'GgGgGgGgBgGgGgGgGgG',
            'ggggggggggggggggggg',
            '        TTT        ',
            '        TTT        ',
            '        TTT        ',
            '       TTTTT       '
        )
        $starRows = $star.Count / 2
        if ($width -lt 19 -or $height -lt 12)
        {
            $pixels = @('   Y   ', ' YYYYY ', '  YYY  ', '  Y Y  ', '  GgG  ', ' GgRgG ', 'GgGgGgG', 'gggTggg')
            $starRows = 2
        }
        $treeWidth = $pixels[0].Length
        $treeHeight = $pixels.Count / 2
        $left = [Math]::Floor(($width - $treeWidth) / 2)
        $top = $height - $treeHeight
        if ($left -lt 0 -or $top -lt 0)
        {
            return @()
        }

        $cells = [System.Collections.Generic.List[object]]::new()
        for ($row = 0; $row -lt $treeHeight; $row++)
        {
            for ($column = 0; $column -lt $treeWidth; $column++)
            {
                $upper = [Christmas]::PixelColor($pixels[$row * 2][$column])
                $lower = [Christmas]::PixelColor($pixels[$row * 2 + 1][$column])
                if ($null -eq $upper -and $null -eq $lower) { continue }
                if ($null -eq $upper) { $upper = [Christmas]::background }
                if ($null -eq $lower) { $lower = [Christmas]::background }
                $cells.Add([pscustomobject]@{
                    X = $left + $column
                    Y = $top + $row
                    IsStar = $row -lt $starRows
                    Cell = [System.Management.Automation.Host.BufferCell]::new([char]0x2580, $upper, $lower, [System.Management.Automation.Host.BufferCellType]::Complete)
                })
            }
        }
        return $cells.ToArray()
    }

    static [void] Erase([int]$x, [int]$y)
    {
        $hit = [Christmas]::original[$y, $x]
        if ($hit.Character -eq ' ' -and $hit.BackgroundColor -eq [Christmas]::background -and $hit.BufferCellType -eq [System.Management.Automation.Host.BufferCellType]::Complete)
        {
            return
        }

        $blank = [System.Management.Automation.Host.BufferCell]::new(' ', [Christmas]::background, [Christmas]::background, [System.Management.Automation.Host.BufferCellType]::Complete)
        [Christmas]::original[$y, $x] = $blank
        [Christmas]::remaining--
        $otherX = -1
        if ($hit.BufferCellType -eq [System.Management.Automation.Host.BufferCellType]::Leading)
        {
            $otherX = $x + 1
        }
        elseif ($hit.BufferCellType -eq [System.Management.Automation.Host.BufferCellType]::Trailing)
        {
            $otherX = $x - 1
        }
        if ($otherX -ge 0 -and $otherX -lt [Christmas]::original.GetUpperBound(1))
        {
            $other = [Christmas]::original[$y, $otherX]
            if ($other.Character -ne ' ' -or $other.BackgroundColor -ne [Christmas]::background -or $other.BufferCellType -ne [System.Management.Automation.Host.BufferCellType]::Complete)
            {
                [Christmas]::original[$y, $otherX] = $blank
                [Christmas]::remaining--
            }
        }
    }

    static [Boolean] Render([System.Management.Automation.Host.BufferCell[,]]$windowBuffer, [Double]$dt, [Double]$speed)
    {
        $width = $windowBuffer.GetUpperBound(1)
        $height = $windowBuffer.GetUpperBound(0)
        $previousTime = [Christmas]::elapsed
        [Christmas]::elapsed += $dt * $speed

        if ($width -gt 0 -and $height -gt 0)
        {
            foreach ($flake in [Christmas]::flakes)
            {
                $first = [Math]::Floor($flake.Y + $previousTime * $flake.Speed)
                $last = [Math]::Floor($flake.Y + [Christmas]::elapsed * $flake.Speed)
                for ($step = $first; $step -le $last; $step++)
                {
                    $cycle = [Math]::Floor($step / $height)
                    $flakeX = ($flake.X + ($cycle % 2)) % $width
                    $flakeY = $step % $height
                    [Christmas]::Erase($flakeX, $flakeY)
                }
            }
        }

        [Array]::Copy([Christmas]::original, $windowBuffer, $windowBuffer.Length)

        if ($width -gt 0 -and $height -gt 0)
        {
            foreach ($flake in [Christmas]::flakes)
            {
                $position = [Math]::Floor($flake.Y + [Christmas]::elapsed * $flake.Speed)
                $cycle = [Math]::Floor($position / $height)
                $flakeX = ($flake.X + ($cycle % 2)) % $width
                $flakeY = $position % $height
                $windowBuffer[$flakeY, $flakeX] = [System.Management.Automation.Host.BufferCell]::new($flake.Character, [ConsoleColor]::White, [Christmas]::background, [System.Management.Automation.Host.BufferCellType]::Complete)
            }
        }

        foreach ($treeCell in [Christmas]::treeCells)
        {
            $underneath = [Christmas]::original[$treeCell.Y, $treeCell.X]
            if ($treeCell.IsStar -or ($underneath.Character -eq ' ' -and $underneath.BackgroundColor -eq [Christmas]::background -and $underneath.BufferCellType -eq [System.Management.Automation.Host.BufferCellType]::Complete))
            {
                if ($treeCell.IsStar -and $underneath.BufferCellType -ne [System.Management.Automation.Host.BufferCellType]::Complete)
                {
                    $otherX = $treeCell.X - 1
                    if ($underneath.BufferCellType -eq [System.Management.Automation.Host.BufferCellType]::Leading) { $otherX = $treeCell.X + 1 }
                    if ($otherX -ge 0 -and $otherX -lt $width -and $windowBuffer[$treeCell.Y, $otherX].BufferCellType -ne [System.Management.Automation.Host.BufferCellType]::Complete)
                    {
                        $windowBuffer[$treeCell.Y, $otherX] = [System.Management.Automation.Host.BufferCell]::new(' ', [Christmas]::background, [Christmas]::background, [System.Management.Automation.Host.BufferCellType]::Complete)
                    }
                }
                $windowBuffer[$treeCell.Y, $treeCell.X] = $treeCell.Cell
            }
        }

        if ([Christmas]::remaining -eq 0 -and [Christmas]::clearedAt -lt 0)
        {
            [Christmas]::clearedAt = [Christmas]::elapsed
        }
        return ([Christmas]::clearedAt -ge 0 -and [Christmas]::elapsed -ge [Math]::Max(3.0, [Christmas]::clearedAt + 1.5))
    }
}
