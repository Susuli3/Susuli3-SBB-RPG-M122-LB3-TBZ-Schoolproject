# Streckenregister

Optionaler Betrachter für das lokale Netz. Der Spielstart lädt keine Fensterbibliotheken.
In diesem Verzeichnis eine neue PowerShell öffnen. Mit Tab und den Pfeiltasten im Register navigieren, mit Esc schliessen.

## Windows mit WPF

```powershell
pwsh -NoProfile -STA -File ./Show-Netz.ps1 -Framework WPF
```

## Avalonia (experimentell)

Für den ersten Aufruf braucht es das .NET 10 SDK, Internet für NuGet und eine grafische Sitzung.
Das Paketprojekt stellt die Bibliotheken im lokalen Ordner lib bereit. Das Spiel selbst benötigt diesen Schritt nie.

```powershell
$rid = [System.Runtime.InteropServices.RuntimeInformation]::RuntimeIdentifier
dotnet publish ./Pakete.csproj -c Release -r $rid --self-contained false -o ./lib
pwsh -NoProfile -File ./Show-Netz.ps1 -Framework Avalonia
```

Bei einem Plattformwechsel lib neu erzeugen. Beide Fenster lesen das Stationsnetz und die direkten Nachbarn.
Die ausführbare Spiellogik und die Auswahl von Fahrten bleiben im Terminal. Beide Fenster sind in dieser Ausgabe noch nicht auf einem Desktop abgenommen.
