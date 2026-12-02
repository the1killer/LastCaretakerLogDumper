param(
    [string]$OutputFile = "voyage_quest_subtitles_dump.json",
    [string]$DataPath = "G:\Users\%USERNAME%\Downloads\FModel\Output\Exports\Voyage\Content\Maps\VoyageWorld2\_OilPumps",
    [string]$Cue4ParsePath = "G:\Users\%USERNAME%\Downloads\retoc\cue4parse.exe",
    [string]$GamePath = "C:\Program Files (x86)\Steam\steamapps\common\Voyage\Voyage",
    [bool]$UseCue4Parse = $true
)

if ($UseCue4Parse) {
    # https://github.com/joric/CUE4Parse.CLI
    $Cue4ParsePath = [System.Environment]::ExpandEnvironmentVariables($Cue4ParsePath);
    if(-Not (Test-Path $Cue4ParsePath)) {
        Write-Error "CUE4Parse executable not found at $Cue4ParsePath"
        exit 1
    }
    Write-Host "Extracting via CUE4Parse... takes 5-8 min...`n"
    $DataPath = (Join-Path -Path (Get-Location) -ChildPath "tempdata")
    & $Cue4ParsePath -f json -i "$GamePath\Content\Paks" -p "Voyage/Content/Audio/VO/*.uasset" -m "$GamePath\Binaries\Win64\Mappings.usmap" -o .\tempdata\audio
}

$jsonFiles = Get-ChildItem -Path .\tempdata\audio -Filter "*.json" -Recurse -File

if ($jsonFiles.Count -eq 0) {
    Write-Warning "No JSON files found under: .\tempdata\audio"
    exit 1
}

$results = [System.Collections.Generic.List[PSObject]]::new()

foreach ($file in $jsonFiles) {
    try {
        $raw = Get-Content -Path $file.FullName -Raw -Encoding UTF8
        $data = $raw | ConvertFrom-Json

        foreach ($entry in $data) {
            $name     = $entry.Name
            $duration = $entry.Properties.duration
            $subtitles = $entry.Properties.Subtitles

            if ($null -eq $subtitles -or $subtitles.Count -eq 0) {
                # skip entries with no subtitles
            } else {
                foreach ($sub in $subtitles) {
                    $text = if ($sub.Text.LocalizedString) {
                        $sub.Text.LocalizedString
                    } elseif ($sub.Text.SourceString) {
                        $sub.Text.SourceString
                    } else {
                        $null
                    }

                    $results.Add([PSCustomObject]@{
                        # File     = $file.FullName
                        Name     = $name
                        Duration = $duration
                        Subtitle = $text
                    })
                }
            }
        }
    } catch {
        Write-Warning "Failed to parse $($file.FullName): $_"
    }
}

Write-Host "Extracted $($results.Count) record(s) from $($jsonFiles.Count) file(s)."

if ($OutputFile) {
    $json = $results | ConvertTo-Json -Depth 5
    $json = $json -replace '\\u0027', "'"
    $json = $json -replace "’", "'"
    $json = $json -replace "\u2019", "'"
    $json = $json -replace '\\u0026', "&"
    
    Set-Content -Path $OutputFile -Value $json -Encoding UTF8
    Write-Host "Results saved to: $OutputFile"
} else {
    $results | ConvertTo-Json -Depth 5
}
