// Une batterie simulée, en charge à 82 %, pour voir l'icône de la barre et son panneau.
DefinitionBlock ("", "SSDT", 2, "TIPPOS", "BATTERIE", 1)
{
    Scope (\_SB)
    {
        Device (ADP1) { Name (_HID, "ACPI0003") Method (_STA) { Return (0x0F) } Method (_PSR) { Return (One) } }
        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A")) Name (_UID, One)
            Method (_STA) { Return (0x1F) }
            Name (INFO, Package () { One, 5000, 4850, One, 11400, 250, 100, 10, 10, "Batterie", "1", "LION", "TippOS" })
            Name (ETAT, Package () { 2, 1500, 3977, 12000 })
            Method (_BIF) { Return (INFO) }
            Method (_BST) { Return (ETAT) }
        }
    }
}
