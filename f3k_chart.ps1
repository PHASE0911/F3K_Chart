# PowerShell-Skript zur Erstellung von HTML-Diagrammen aus allen CSV-Dateien im Ordner
#
# ANLEITUNG:
# 1. Speichern Sie dieses Skript im selben Ordner wie Ihre CSV-Dateien.
# 2. Klicken Sie mit der rechten Maustaste auf die Skriptdatei und wählen Sie "Mit PowerShell ausführen".
# 3. Das Skript erstellt für jede CSV-Datei eine separate HTML-Datei und öffnet diese.

# --- Konfiguration ---
# Das Skript sucht nach allen .csv-Dateien im aktuellen Ordner.
$csvFiles = Get-ChildItem -Path . -Filter *.csv

if (-not $csvFiles) {
    Write-Host "Fehler: Keine CSV-Dateien im aktuellen Ordner gefunden." -ForegroundColor Red
    Read-Host "Drücken Sie Enter, um das Skript zu beenden."
    exit
}

# Schleife durch jede gefundene CSV-Datei
foreach ($csvFile in $csvFiles) {
    $csvPath = $csvFile.FullName
    $htmlPath = Join-Path -Path $PSScriptRoot -ChildPath "$($csvFile.BaseName).html"

    Write-Host "Verarbeite $($csvFile.Name)..."
    $data = Import-Csv -Path $csvPath

    # Erstellt die Datenpunkte für das Diagramm im JSON-Format
    $altitudeDataPoints = @()
    $vspeedDataPoints = @()
    foreach ($row in $data) {
        # Erstellt ein DateTime-Objekt. Wichtig für die korrekte Sortierung und Darstellung auf der Zeitachse.
        try {
            $timestamp = [datetime]::ParseExact($($row.Date) + " " + $($row.Time), "yyyy-MM-dd HH:mm:ss.fff", $null)
        } catch {
            # Fallback für Zeitformate ohne Millisekunden
            try {
                $timestamp = [datetime]::ParseExact($($row.Date) + " " + $($row.Time), "yyyy-MM-dd HH:mm:ss", $null)
            } catch {
                Write-Warning "Konnte Datum/Zeit nicht parsen in Zeile: $($row | Out-String)"
                continue # Nächste Zeile verarbeiten
            }
        }
        
        $altitudeDataPoints += [PSCustomObject]@{
            x = $timestamp.ToString("o") # ISO 8601 Format
            y = [double]$row.'Altitude(m)'
        }
        $vspeedDataPoints += [PSCustomObject]@{
            x = $timestamp.ToString("o")
            y = [double]$row.'VSpeed(m/s)'
        }
    }
    $altitudeDataPointsJson = $altitudeDataPoints | ConvertTo-Json -Compress
    $vspeedDataPointsJson = $vspeedDataPoints | ConvertTo-Json -Compress

    # Erstellt den HTML-Inhalt mit dem Diagramm
    $htmlContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>Flugdaten-Analyse: &copy; Phase5</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/chartjs-adapter-date-fns/dist/chartjs-adapter-date-fns.bundle.min.js"></script>
</head>
<body>
    <h1 style="text-align: center;">Flugdaten-Analyse: &copy; Phase5</h1>
    <div style="width: 80%; margin: auto;">
        <canvas id="myChart-$($csvFile.BaseName)"></canvas>
    </div>   
    <script>
        // Eindeutige ID für das Canvas-Element sicherstellen
        const canvasId = 'myChart-' + '$($csvFile.BaseName)'.replace(/[^a-zA-Z0-9]/g, '');
        document.querySelector('canvas').id = canvasId;

        const altitudeData = $altitudeDataPointsJson;
        const vspeedData = $vspeedDataPointsJson;

        const ctx = document.getElementById(canvasId).getContext('2d');
        const myChart = new Chart(ctx, {
            type: 'line',
            data: {
                datasets: [{
                    label: 'Hoehe (m)',
                    data: altitudeData,
                    borderColor: 'rgb(75, 192, 192)',
                    tension: 0.1,
                    pointRadius: 0, // Keine Punkte für eine glattere Linie
                    yAxisID: 'y'
                }, {
                    label: 'VSpeed (m/s)',
                    data: vspeedData,
                    borderColor: 'rgb(255, 99, 132)', // Rot
                    tension: 0.1,
                    pointRadius: 0,
                    yAxisID: 'y1'
                }]
            },
            options: {
                scales: {
                    x: {
                        type: 'time',
                        title: {
                            display: true,
                            text: 'Zeit'
                        }
                    },
                    y: {
                        type: 'linear',
                        display: true,
                        position: 'left',
                        title: {
                            display: true,
                            text: 'Hoehe (m)'
                        }
                    },
                    y1: {
                        type: 'linear',
                        display: true,
                        position: 'right',
                        title: {
                            display: true,
                            text: 'VSpeed (m/s)'
                        },
                        grid: {
                            drawOnChartArea: false, // nur die Achse und Beschriftung zeichnen
                        }
                    }
                },
                plugins: {
                    tooltip: {
                        mode: 'index',
                        intersect: false
                    }
                }
            }
        });
    </script>
</body>
</html>
"@

    # Schreibt den HTML-Inhalt in eine Datei
    Write-Host "Erstelle Diagramm-Datei: $htmlPath"
    $htmlContent | Out-File -FilePath $htmlPath -Encoding UTF8

    # Öffnet die HTML-Datei im Standardbrowser
    Write-Host "Öffne das Diagramm im Browser..."
    Start-Process $htmlPath
}

Write-Host "Alle CSV-Dateien wurden verarbeitet." -ForegroundColor Green
Read-Host "Drücken Sie Enter, um das Skript zu beenden."
