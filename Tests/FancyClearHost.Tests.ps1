#Requires -Modules PSScriptAnalyzer

BeforeAll {
    $moduleDir = "$PSScriptRoot\..\FancyClearHost\"
    . "$moduleDir\Private\Christmas.ps1"
}

Describe 'Christmas animation' {
    It 'clears the original content, draws a tree, and finishes' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(12, 22)
        $cell = [System.Management.Automation.Host.BufferCell]::new(' ', [ConsoleColor]::White, (Get-Host).UI.RawUI.BackgroundColor, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 12; $y++) {
            for ($x = 0; $x -lt 22; $x++) {
                $buffer[$y, $x] = $cell
            }
        }
        $letter = $cell
        $letter.Character = 'X'
        $buffer[10, 0] = $letter
        [Christmas]::Init($buffer)
        [Christmas]::flakes = @()
        $firstFinished = [Christmas]::Render($buffer, 0.1, 1.0)
        $preserved = $buffer[10, 0].Character
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(12, 22)
        [Christmas]::flakes = @([pscustomobject]@{ X = 0; Y = 10.0; Speed = 0.0; Character = '*' })
        [void][Christmas]::Render($buffer, 0.0, 1.0)
        $lastFinished = [Christmas]::Render($buffer, 3.0, 1.0)
        $treeCell = $buffer[10, 10].Character
        [Christmas]::Term()
        @($firstFinished, $preserved, $lastFinished, $treeCell)
'@
        $result[0] | Should -BeFalse
        $result[1] | Should -Be 'X'
        $result[2] | Should -BeTrue
        $result[3] | Should -Be ([char]0x2580)
    }

    It 'permanently removes a character hit by a snowflake' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(8, 12)
        $blank = [System.Management.Automation.Host.BufferCell]::new(' ', [ConsoleColor]::White, (Get-Host).UI.RawUI.BackgroundColor, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 8; $y++) {
            for ($x = 0; $x -lt 12; $x++) { $buffer[$y, $x] = $blank }
        }
        $letter = $blank
        $letter.Character = 'X'
        $buffer[2, 3] = $letter
        [Christmas]::Init($buffer)
        [Christmas]::flakes = @([pscustomobject]@{ X = 3; Y = 2.0; Speed = 1.0; Character = '*' })
        [void][Christmas]::Render($buffer, 0.0, 1.0)
        $onHit = $buffer[2, 3].Character
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(8, 12)
        [void][Christmas]::Render($buffer, 1.0, 1.0)
        $afterHit = $buffer[2, 3].Character
        [Christmas]::Term()
        @($onHit, $afterHit)
'@
        $result[0] | Should -Be '*'
        $result[1] | Should -Be ' '
    }

    It 'draws the star over text without clearing the underlying character' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(22, 42)
        $cell = [System.Management.Automation.Host.BufferCell]::new('X', [ConsoleColor]::White, (Get-Host).UI.RawUI.BackgroundColor, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 22; $y++) {
            for ($x = 0; $x -lt 42; $x++) { $buffer[$y, $x] = $cell }
        }
        [Christmas]::Init($buffer)
        [Christmas]::flakes = @()
        $star = [Christmas]::treeCells | Where-Object IsStar | Select-Object -First 1
        $branch = [Christmas]::treeCells | Where-Object { -not $_.IsStar } | Select-Object -First 1
        [void][Christmas]::Render($buffer, 0.0, 1.0)
        $result = @($buffer[$star.Y, $star.X].Character, [Christmas]::original[$star.Y, $star.X].Character, $buffer[$branch.Y, $branch.X].Character)
        [Christmas]::Term()
        $result
'@
        $result[0] | Should -Be ([char]0x2580)
        $result[1] | Should -Be 'X'
        $result[2] | Should -Be 'X'
    }

    It 'clears every crossed row even when a frame is delayed' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(8, 12)
        $cell = [System.Management.Automation.Host.BufferCell]::new('X', [ConsoleColor]::White, (Get-Host).UI.RawUI.BackgroundColor, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 8; $y++) {
            for ($x = 0; $x -lt 12; $x++) { $buffer[$y, $x] = $cell }
        }
        [Christmas]::Init($buffer)
        [Christmas]::flakes = @([pscustomobject]@{ X = 2; Y = 0.0; Speed = 4.0; Character = '*' })
        [void][Christmas]::Render($buffer, 1.0, 1.0)
        $result = @([Christmas]::original[1, 2].Character, [Christmas]::original[3, 2].Character, [Christmas]::original[5, 2].Character)
        [Christmas]::Term()
        $result
'@
        $result[0] | Should -Be ' '
        $result[1] | Should -Be ' '
        $result[2] | Should -Be 'X'
    }

    It 'reaches every cell in an odd-width screen and finishes' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(8, 12)
        $cell = [System.Management.Automation.Host.BufferCell]::new('X', [ConsoleColor]::White, (Get-Host).UI.RawUI.BackgroundColor, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 8; $y++) {
            for ($x = 0; $x -lt 12; $x++) { $buffer[$y, $x] = $cell }
        }
        [Christmas]::Init($buffer)
        [void][Christmas]::Render($buffer, 6.0, 1.0)
        $remaining = [Christmas]::remaining
        $finished = [Christmas]::Render($buffer, 1.5, 1.0)
        [Christmas]::Term()
        @($remaining, $finished)
'@
        $result[0] | Should -Be 0
        $result[1] | Should -BeTrue
    }
}

Describe "FancyClearHost" {
    It "shows no warnings and errors of PSScriptAnalyzer" {
        $result = Invoke-ScriptAnalyzer -Path $moduleDir -Recurse
        $result | Out-String | Write-Host
        $result.Count | Should -Be 0
    }
}


