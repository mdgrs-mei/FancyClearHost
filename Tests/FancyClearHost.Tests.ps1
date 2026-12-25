#Requires -Modules PSScriptAnalyzer

BeforeAll {
    $moduleDir = "$PSScriptRoot\..\FancyClearHost\"
    . "$moduleDir\Private\Christmas.ps1"
}

Describe 'Christmas animation' {
    It 'clears the original content, draws a tree, and finishes' {
        $result = Invoke-Expression @'
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(12, 22)
        $cell = [System.Management.Automation.Host.BufferCell]::new('X', [ConsoleColor]::White, [ConsoleColor]::Black, [System.Management.Automation.Host.BufferCellType]::Complete)
        for ($y = 0; $y -lt 12; $y++) {
            for ($x = 0; $x -lt 22; $x++) {
                $buffer[$y, $x] = $cell
            }
        }
        [Christmas]::Init($buffer)
        $firstFinished = [Christmas]::Render($buffer, 0.1, 1.0)
        $preserved = $buffer[10, 0].Character
        $buffer = [System.Management.Automation.Host.BufferCell[,]]::new(12, 22)
        $lastFinished = [Christmas]::Render($buffer, 3.4, 1.0)
        $treeCell = $buffer[10, 10].Character
        [Christmas]::Term()
        @($firstFinished, $preserved, $lastFinished, $treeCell)
'@
        $result[0] | Should -BeFalse
        $result[1] | Should -Be 'X'
        $result[2] | Should -BeTrue
        $result[3] | Should -Be '|'
    }
}

Describe "FancyClearHost" {
    It "shows no warnings and errors of PSScriptAnalyzer" {
        $result = Invoke-ScriptAnalyzer -Path $moduleDir -Recurse
        $result | Out-String | Write-Host
        $result.Count | Should -Be 0
    }
}


