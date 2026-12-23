#requires -Version 7.6
# Die Referenz wird immer aus demselben Netz wie der Atlas erzeugt.
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../../Gemeinsam/Gemeinsam.psd1') -Function Read-JrpgXml -ErrorAction Stop
$base = Join-Path $PSScriptRoot '../../../Module/Strecke/Daten'
$docs = Join-Path $PSScriptRoot '../../../Dokumentation'
$source = Read-JrpgXml (Join-Path $base 'Schweiz.xml') (Join-Path $base 'Schweiz.xsd')
$style = Read-JrpgXml (Join-Path $docs 'Vorlagen/Streckennetz.xslt')
$transform = [System.Xml.Xsl.XslCompiledTransform]::new()
$transform.Load($style, [System.Xml.Xsl.XsltSettings]::Default, $null)
$writer = [System.Xml.XmlWriter]::Create((Join-Path $docs 'Streckenregister.html'), $transform.OutputSettings)
try { $transform.Transform($source, $null, $writer) }
finally { $writer.Dispose() }
