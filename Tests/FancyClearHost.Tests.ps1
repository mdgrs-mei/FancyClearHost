#Requires -Modules PSScriptAnalyzer

BeforeAll {
    $moduleDir = "$PSScriptRoot\..\FancyClearHost\"
    . "$moduleDir\Private\Christmas.ps1"
    $christmas = 'Christmas' -as [type]

    function New-TestBuffer {
        param(
            [int]$Height,
            [int]$Width,
            [char]$Character = ' '
        )

        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new($Height, $Width)
        $cell = [System.Management.Automation.Host.BufferCell]::new(
            $Character,
            [ConsoleColor]::White,
            (Get-Host).UI.RawUI.BackgroundColor,
            [System.Management.Automation.Host.BufferCellType]::Complete
        )
        for ($y = 0; $y -lt $Height; $y++) {
            for ($x = 0; $x -lt $Width; $x++) {
                $buffer[$y, $x] = $cell
            }
        }
        return ,$buffer
    }
}

Describe 'Christmas animation' {
    AfterEach {
        $christmas::Term()
    }

    It 'keeps text until a flake reaches it and then finishes with the tree visible' {
        $buffer = New-TestBuffer -Height 12 -Width 22
        $letter = $buffer[10, 0]
        $letter.Character = 'X'
        $buffer[10, 0] = $letter
        $christmas::Init($buffer)
        $christmas::flakes = @()

        $christmas::Render($buffer, 0.1, 1.0) | Should -BeFalse
        $buffer[10, 0].Character | Should -Be 'X'

        $christmas::flakes = @([pscustomobject]@{
            X = 0
            Y = 10.0
            Speed = 0.0
            Character = '*'
        })
        [void]$christmas::Render($buffer, 0.0, 1.0)
        $christmas::Render($buffer, 3.0, 1.0) | Should -BeTrue
        $buffer[10, 10].Character | Should -Be ([char]0x2580)
    }

    It 'permanently removes a character hit by a snowflake' {
        $buffer = New-TestBuffer -Height 8 -Width 12
        $letter = $buffer[2, 3]
        $letter.Character = 'X'
        $buffer[2, 3] = $letter
        $christmas::Init($buffer)
        $christmas::flakes = @([pscustomobject]@{
            X = 3
            Y = 2.0
            Speed = 1.0
            Character = '*'
        })

        [void]$christmas::Render($buffer, 0.0, 1.0)
        $buffer[2, 3].Character | Should -Be '*'

        [void]$christmas::Render($buffer, 1.0, 1.0)
        $buffer[2, 3].Character | Should -Be ' '
    }

    It 'clears both cells of a wide character when either half is hit' -ForEach @(
        @{ HitColumn = 2 }
        @{ HitColumn = 3 }
    ) {
        $buffer = New-TestBuffer -Height 8 -Width 12
        $leading = $buffer[2, 2]
        $leading.Character = [char]0x4e00
        $leading.BufferCellType = [System.Management.Automation.Host.BufferCellType]::Leading
        $buffer[2, 2] = $leading
        $trailing = $buffer[2, 3]
        $trailing.BufferCellType = [System.Management.Automation.Host.BufferCellType]::Trailing
        $buffer[2, 3] = $trailing
        $christmas::Init($buffer)
        $christmas::flakes = @([pscustomobject]@{
            X = $HitColumn
            Y = 2.0
            Speed = 0.0
            Character = '*'
        })

        [void]$christmas::Render($buffer, 0.0, 1.0)

        $christmas::original[2, 2].BufferCellType | Should -Be ([System.Management.Automation.Host.BufferCellType]::Complete)
        $christmas::original[2, 3].BufferCellType | Should -Be ([System.Management.Automation.Host.BufferCellType]::Complete)
        $christmas::remaining | Should -Be 0
    }

    It 'draws the star over text while leaving the rest of the tree behind it' {
        $buffer = New-TestBuffer -Height 22 -Width 42 -Character 'X'
        $christmas::Init($buffer)
        $christmas::flakes = @()

        [void]$christmas::Render($buffer, 0.0, 1.0)

        $buffer[9, 20].Character | Should -Be ([char]0x2580)
        $christmas::original[9, 20].Character | Should -Be 'X'
        $buffer[20, 20].Character | Should -Be 'X'
    }

    It 'clears every crossed row even when a frame is delayed' {
        $buffer = New-TestBuffer -Height 8 -Width 12 -Character 'X'
        $christmas::Init($buffer)
        $christmas::flakes = @([pscustomobject]@{
            X = 2
            Y = 0.0
            Speed = 4.0
            Character = '*'
        })

        [void]$christmas::Render($buffer, 1.0, 1.0)

        $christmas::original[1, 2].Character | Should -Be ' '
        $christmas::original[3, 2].Character | Should -Be ' '
        $christmas::original[5, 2].Character | Should -Be 'X'
    }

    It 'reaches every cell in an odd-width screen and finishes' {
        $buffer = New-TestBuffer -Height 8 -Width 12 -Character 'X'
        $christmas::Init($buffer)

        [void]$christmas::Render($buffer, 6.0, 1.0)
        $christmas::remaining | Should -Be 0
        $christmas::Render($buffer, 1.5, 1.0) | Should -BeTrue
    }
}

Describe 'FancyClearHost' {
    It 'shows no warnings and errors of PSScriptAnalyzer' {
        $result = Invoke-ScriptAnalyzer -Path $moduleDir -Recurse
        $result | Out-String | Write-Host
        $result.Count | Should -Be 0
    }
}
