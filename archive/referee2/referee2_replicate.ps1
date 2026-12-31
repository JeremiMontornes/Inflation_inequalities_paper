param(
    [string]$PaperRoot,
    [string]$BuildRoot
)

$ErrorActionPreference = 'Stop'
if (-not $PaperRoot) { $PaperRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }
if (-not $BuildRoot) { $BuildRoot = Join-Path (Split-Path $PaperRoot -Parent) 'build-figures-tables' }

function Count-Pattern([string[]]$Lines, [string]$Pattern) {
    return @($Lines | Select-String -Pattern $Pattern).Count
}

$main = Join-Path $PaperRoot 'main.tex'
$log = Join-Path $PaperRoot 'main.log'
$lines = Get-Content -LiteralPath $log
$texFiles = @($main) + @(Get-ChildItem -LiteralPath (Join-Path $PaperRoot 'appendices') -File -Filter '*.tex' | Select-Object -ExpandProperty FullName)
$references = foreach ($file in $texFiles) {
    $text = Get-Content -LiteralPath $file -Raw
    foreach ($match in [regex]::Matches($text, '\\includegraphics(?:\[[^]]*\])?\{([^}]+)\}')) {
        [pscustomobject]@{ File = $file; Graphic = $match.Groups[1].Value }
    }
}
$activeReferences = @($references | Where-Object { $_.File -eq $main -or $_.File -eq (Join-Path $PaperRoot 'appendices\counterfactuals_appendix.tex') })
$missing = @($activeReferences | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PaperRoot $_.Graphic)) })
$notPng = @($activeReferences | Where-Object { $_.Graphic -notmatch '\.png$' })

"Active graphic references: $($activeReferences.Count); missing: $($missing.Count); non-PNG: $($notPng.Count)"
"LaTeX errors: $(Count-Pattern $lines '^!')"
"Overfull hbox: $(Count-Pattern $lines '^Overfull \\hbox'); overfull vbox: $(Count-Pattern $lines '^Overfull \\vbox')"
"Underfull hbox: $(Count-Pattern $lines '^Underfull \\hbox'); underfull vbox: $(Count-Pattern $lines '^Underfull \\vbox')"
"LaTeX warnings: $(Count-Pattern $lines 'LaTeX Warning:')"

$path = Join-Path $BuildRoot 'cache\policy_total_cpi_counterfactuals_all_countries\output\policy_total_cpi_counterfactual_ea_policy_sample.csv'
$rows = Import-Csv -LiteralPath $path
$means = @{}
foreach ($group in ($rows | Where-Object { [int]$_.year -in 2021, 2022, 2023 } | Group-Object scenario, year)) {
    $means[$group.Name] = [double](($group.Group | Measure-Object -Property value -Average).Average)
}
foreach ($year in 2022, 2023) {
    $prior = $year - 1
    $observed = 100 * ($means["Observed, euro area, $year"] / $means["Observed, euro area, $prior"] - 1)
    $counterfactual = 100 * ($means["Counterfactual without measures, euro area, $year"] / $means["Counterfactual without measures, euro area, $prior"] - 1)
    "${year} annual-average inflation: observed=$([math]::Round($observed, 6)); no-policy=$([math]::Round($counterfactual, 6)); observed-minus-no-policy=$([math]::Round($observed - $counterfactual, 6)) pp"
}

$manifest = Import-Csv -LiteralPath (Join-Path $BuildRoot 'cache\manifests\build_all_exports_manifest.csv')
$status = $manifest | Group-Object status | Sort-Object Name
"Last build manifest: " + (($status | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ', ')
$failed = @(Import-Csv -LiteralPath (Join-Path $BuildRoot 'cache\policy_total_cpi_counterfactuals_all_countries\output\policy_total_cpi_counterfactual_failed_countries.csv'))
"Current failed-country export rows: $($failed.Count)"
