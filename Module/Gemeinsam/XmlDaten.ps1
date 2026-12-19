#requires -Version 7.6
# Lokale XML-Dateien liefern Werte. Es werden keine Ausdrücke ausgeführt.
function Read-JrpgXml {
    param([string]$Path, [string]$Schema)
    $ErrorActionPreference = 'Stop'
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null
    $settings.MaxCharactersInDocument = 8000000
    if ($Schema) {
        $settings.Schemas.XmlResolver = $null
        [void]$settings.Schemas.Add($null, $Schema)
        $settings.ValidationType = [System.Xml.ValidationType]::Schema
    }
    $reader = [System.Xml.XmlReader]::Create($Path, $settings)
    try {
        $document = [System.Xml.XmlDocument]::new()
        $document.XmlResolver = $null
        $document.Load($reader)
        return $document
    }
    finally { $reader.Dispose() }
}
