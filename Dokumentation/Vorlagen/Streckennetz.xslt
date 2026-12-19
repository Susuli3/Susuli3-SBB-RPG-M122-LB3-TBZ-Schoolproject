<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="html" encoding="utf-8" indent="yes"/>
    <xsl:key name="station" match="Halt" use="@id"/>
    <xsl:template match="/Schweiz">
        <html lang="de-CH">
            <head>
                <meta charset="utf-8"/>
                <title>SBB JRPG · Streckenregister</title>
                <meta name="viewport" content="width=device-width, initial-scale=1"/>
                <link rel="stylesheet" href="CODE-GUIDE.css"/>
                <link rel="stylesheet" href="Streckenregister.css"/>
            </head>
            <body>
                <header>
                    <h1>Streckenregister</h1>
                    <p><xsl:value-of select="count(Bahnhoefe/Halt)"/> Bahnhöfe · <xsl:value-of select="count(Strecken/Gleis)"/> Verbindungen · lokale Spielrunden</p>
                </header>
                <main>
                    <a href="CODE-GUIDE.html#strecke">Zum technischen Handbuch</a>
                    <p>Die Zahlen geben die Fahrzeit zum nächsten Halt an. Bei Zwischenhalten kommt eine Halterunde dazu. Live-Zeiten können abweichen.</p>
                    <label for="filter">Bahnhof, Kanton oder Region</label>
                    <input id="filter" type="search" placeholder="z. B. Tessin"/>
                    <span id="count" aria-live="polite"></span>
                    <table>
                        <thead><tr><th>Kanton</th><th>Bahnhof</th><th>Region</th><th>Direkte Ziele · Runden</th></tr></thead>
                        <tbody>
                            <xsl:for-each select="Bahnhoefe/Halt">
                                <xsl:sort select="@kanton"/>
                                <xsl:sort select="@name"/>
                                <xsl:variable name="id" select="@id"/>
                                <tr id="{@id}">
                                    <td><xsl:value-of select="@kanton"/></td>
                                    <th scope="row"><xsl:value-of select="@name"/></th>
                                    <td><xsl:value-of select="@region"/></td>
                                    <td>
                                        <xsl:for-each select="/Schweiz/Strecken/Gleis[@von=$id or @nach=$id]">
                                            <xsl:variable name="ziel" select="(@von | @nach)[. != $id]"/>
                                            <a href="#{$ziel}"><xsl:value-of select="key('station',$ziel)/@name"/> · <xsl:value-of select="@zuege"/></a>
                                        </xsl:for-each>
                                    </td>
                                </tr>
                            </xsl:for-each>
                        </tbody>
                    </table>
                </main>
                <script src="Streckenregister.js"></script>
            </body>
        </html>
    </xsl:template>
</xsl:stylesheet>
