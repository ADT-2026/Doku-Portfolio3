# Compile the LaTeX project using the shared Python build script.
# Usage: ./compile.ps1 [main.tex] [--no-clean-after]

$ErrorActionPreference = "Stop"
$BuildArguments = @($args)
$PythonCommand = $null
$PythonArguments = @()

foreach ($name in @("py", "python", "python3")) {
    $candidate = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($null -ne $candidate) {
        $PythonCommand = $candidate.Source
        if ($name -eq "py") {
            $PythonArguments = @("-3")
        }
        break
    }
}

if ($null -eq $PythonCommand) {
    Write-Error "Python 3 was not found in PATH. Install it from https://www.python.org/downloads/."
    exit 1
}

$BuildScript = Join-Path $PSScriptRoot "compile.py"
if (-not (Test-Path -LiteralPath $BuildScript -PathType Leaf)) {
    Write-Error "compile.py not found next to this script."
    exit 1
}

Push-Location -LiteralPath $PSScriptRoot
try {
    & $PythonCommand @PythonArguments $BuildScript @BuildArguments
    $BuildExitCode = $LASTEXITCODE
}
finally {
    Pop-Location
}
exit $BuildExitCode
