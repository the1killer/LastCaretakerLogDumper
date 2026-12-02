# extract_maze_numbers.ps1
# Generates voyage_maze_numbers_dump.json from FModel JSON data exports,
# replicating what main.lua does in-game but without needing to run the game.
#
# Reads BP_Maze_RoomNumber_C actors and their DecalComponent children from
# the exported level JSON files to extract the 3-digit room numbers.
#
# Usage: .\extract_maze_numbers.ps1 [-DataPath <path_to_folder>]

param(
    [string]$DataPath = "G:\Users\%USERNAME%\Downloads\FModel\Output\Exports\Voyage\Content\Maps\VoyageWorld2\_OilPumps",
    [string]$Cue4ParsePath = "G:\Users\%USERNAME%\Downloads\retoc\cue4parse.exe",
    [string]$GamePath = "C:\Program Files (x86)\Steam\steamapps\common\Voyage\Voyage",
    [bool]$UseCue4Parse = $true
)

$exe_file = "$GamePath\Binaries\Win64\VoyageSteam-Win64-Shipping.exe"
if (-not (Test-Path -LiteralPath $exe_file)) {
    Write-Error "Game executable not found at $exe_file"
    exit 1
}


if($UseCue4Parse) {
    # https://github.com/joric/CUE4Parse.CLI
    # cue4parse.exe -i "C:\Program Files (x86)\Steam\steamapps\common\Voyage\Voyage\Content\Paks" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/BTNG5AVC8BRSKAVK26CN42D8D.umap" -f json -m Mappings.usmap
    $Cue4ParsePath = [System.Environment]::ExpandEnvironmentVariables($Cue4ParsePath);
    if(-Not (Test-Path $Cue4ParsePath)) {
        Write-Error "CUE4Parse executable not found at $Cue4ParsePath"
        exit 1
    }
    Write-Host "Extracting via CUE4Parse... takes 5-8 min...`n"
    $DataPath = (Join-Path -Path (Get-Location) -ChildPath "tempdata")
    & $Cue4ParsePath -i "$GamePath\Content\Paks" -y -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/ECU5E3FO93VHNOHB73N1NFFKC.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/3F37SJ7RAZN4U36FLY6RGF1O1.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/3HVJBPH3CCHRWDXLY3CSN3IP3.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/0G2UEJM0CNVCJB6PC39VJAEQX.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/0Z55T8GW2G19YF46828X322U5.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/CYAFI0CD8L0MGZ0HMB96V854D.umap" -p "Voyage/Content/Maps/VoyageWorld2/_Generated_/CVSPFNM6MZZEVNU00A2Y2MBR9.umap" -f json -m "$GamePath\Binaries\Win64\Mappings.usmap" -o $DataPath
    Write-Host "Data extracted to $DataPath"
    # strip filename off path
    $DataPath = (Join-Path -Path $DataPath -ChildPath "Voyage\Content\Maps\VoyageWorld2\_Generated_")
}

# ---------------------------------------------------------------------------
# 1. Find and load JSON data files
# ---------------------------------------------------------------------------

$Path = [System.Environment]::ExpandEnvironmentVariables($DataPath)
if (-not (Test-Path $Path)) {
    Write-Error "Data path not found: $Path"
    exit 1
}

$jsonFiles = Get-ChildItem -Path $Path -Filter "*.json"

if ($jsonFiles.Count -eq 0) {
    Write-Error "No JSON files found in: $Path"
    exit 1
}

Write-Host "Found $($jsonFiles.Count) data file(s) to process."

# ---------------------------------------------------------------------------
# 2. Parse all objects from the JSON files
# ---------------------------------------------------------------------------
$allObjects = @()

foreach ($file in $jsonFiles) {
    Write-Host "Loading $($file.Name)..."
    $data = Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $allObjects += $data
    Write-Host "  Loaded $($data.Count) objects."
}

# ---------------------------------------------------------------------------
# 3. Find BP_Module_OilPump_Whale_C bodies
# ---------------------------------------------------------------------------
$actors = $allObjects | Where-Object { $_.Name -eq "Body" }
Write-Host "Found $($actors.Count) BP_Module_OilPump_Whale_C actors."

# ---------------------------------------------------------------------------
# 4. Find location objects 
# ---------------------------------------------------------------------------

$locations = @() 
foreach ($a in $actors) {
    if ($null -ne $a.Properties -and $null -ne $a.Properties.RelativeLocation) {
        $location = $a.Properties.RelativeLocation
        $locations += $location
    }
}

Write-Host "Indexed $($locations.Count) locations for BP_Module_OilPump_Whale_C bodies."

function Get-LatLonFromMapCoords {
    param (
        [double]$X,
        [double]$Y
    )

    $ReferencePoints = @(
        [pscustomobject]@{ X = -104096.06372284;  Y =  -16634.833630295; Longitude = -10; Latitude =  -2 }  # NDNs Node -10,-2
        [pscustomobject]@{ X =  296034.28195185;  Y =  -16646.82228586;  Longitude =  30; Latitude =  -2 }  # NDNs Node  30,-2
        [pscustomobject]@{ X =  545611.42042398;  Y =  -16682.757095246; Longitude =  55; Latitude =  -2 }  # NDNs Node  55,-2
        [pscustomobject]@{ X =  845354.16623852;  Y =  -16623.40624054;  Longitude =  84; Latitude =  -2 }  # NDNs Node  84,-2
        [pscustomobject]@{ X = 1095476.7723232;   Y =  -16733.820756782; Longitude = 110; Latitude =  -2 }  # NDNs Node 110,-2
        [pscustomobject]@{ X = 1495063.7860711;   Y =  -16926.391849368; Longitude = 150; Latitude =  -2 }  # NDNs Node 150,-2
        [pscustomobject]@{ X =  695606.68111178;  Y = -166621.95089079;  Longitude =  70; Latitude = -17 }  # NDNs Node  70,-17
        [pscustomobject]@{ X =  695749.95512462;  Y = -416454.76491902;  Longitude =  70; Latitude = -42 }  # NDNs Node  70,-42
        [pscustomobject]@{ X =  695687.08813581;  Y = -816572.22171484;  Longitude =  70; Latitude = -82 }  # NDNs Node  70,-82
        [pscustomobject]@{ X =  695504.92162631;  Y =  133264.42817258;  Longitude =  70; Latitude =  14 }  # NDNs Node  70, 14
        [pscustomobject]@{ X =  695312.33305742;  Y =  383013.10447412;  Longitude =  70; Latitude =  38 }  # NDNs Node  70, 38
        [pscustomobject]@{ X =  695386.51822651;  Y =  783130.57702177;  Longitude =  70; Latitude =  78 }  # NDNs Node  70, 78
    )

    # ---------------------------------------------------------------------------
    # Compute linear scale/offset coefficients
    #   X scale: widest horizontal pair  -> index 0 (-10,-2)  and index 5 (150,-2)
    #   Y scale: widest vertical pair    -> index 8 (70,-82)  and index 11 (70,78)
    # ---------------------------------------------------------------------------
    $P1 = $ReferencePoints[0]   # (-10, -2)  – leftmost longitude
    $P2 = $ReferencePoints[5]   # (150, -2)  – rightmost longitude
    $P3 = $ReferencePoints[8]   # (70,  -82) – lowest latitude
    $P4 = $ReferencePoints[11]  # (70,   78) – highest latitude

    $ScaleX  = ($P2.Longitude - $P1.Longitude) / ($P2.X - $P1.X)
    $OffsetX = $P1.Longitude - $P1.X * $ScaleX

    $ScaleY  = ($P4.Latitude - $P3.Latitude) / ($P4.Y - $P3.Y)
    $OffsetY = $P3.Latitude - $P3.Y * $ScaleY

    # ---------------------------------------------------------------------------
    # Convert and output
    # ---------------------------------------------------------------------------
    [pscustomobject]@{
        Longitude = $X * $ScaleX + $OffsetX
        Latitude  = $Y * $ScaleY + $OffsetY
    }
}

# ---------------------------------------------------------------------------
# 5. Build the output data
# ---------------------------------------------------------------------------
$dump = @()

foreach ($l in $locations) {
    # get lat/lon from map coords
    $latlon = Get-LatLonFromMapCoords -X $l.X -Y $l.Y

    $dump += [PSCustomObject]@{
        X = $l.X
        Y = $l.Y
        Z = $l.Z
        Latitude  = $latlon.Latitude
        Longitude = $latlon.Longitude
    }
}

# Sort by numeric ID (matching Lua behavior)
$dump = $dump | Sort-Object { [double]$_.X }

Write-Host "Extracted $($dump.Count) BP_Module_OilPump_Whale_C locations."

# ---------------------------------------------------------------------------
# 6. Write output JSON (matching the format of voyage_maze_numbers_dump.json)
# ---------------------------------------------------------------------------
$outputPath = Join-Path $PSScriptRoot "voyage_oilpumps.json"

# Build ordered output matching the Lua script's key order
# build_number = "FModel Export"
$outputData = [ordered]@{
    data         = @($dump | ForEach-Object {
        [ordered]@{
            X = $_.X
            Y = $_.Y
            Z = $_.Z
            Latitude  = $_.Latitude
            Longitude = $_.Longitude
        }
    })
}

$json = $outputData | ConvertTo-Json -Depth 10
# Fix indentation to 2 spaces (PowerShell defaults to 4)
$json = $json -replace "    ", "  "

Set-Content -Path $outputPath -Value $json -Encoding UTF8
Write-Host "Output written to: $outputPath"