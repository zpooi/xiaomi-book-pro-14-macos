/*
 * SSDT-PL1-35W: cap CPU package PL1 (long-duration power limit) at 35 W on Darwin only.
 * Target: TIMI A34R / TM2129-02N, i7-11390H (Tiger Lake-H35).
 *
 * Source of the register layout: OEM DSDT (XMCC XMCC2129), root scope:
 *   OperationRegion (CPWR, SystemMemory, \_SB.PC00.GMHB () + 0x5000, 0x1000)
 *   Field (CPWR, ByteAcc, NoLock, Preserve) {
 *       Offset (0x938), PWRU, 4,
 *       Offset (0x9A0), PPL1, 15, PL1E, 1, CLP1, 1 }
 *   -> PL1 is at MCHBAR + 0x59A0 with the same bit layout as MSR 0x610 bits 16:0:
 *      bits 14:0 = limit in 1/8 W units, bit 15 = enable, bit 16 = clamp.
 *   35 W * 8 = 280 (0x118).
 *
 * Guards (all read-only checks happen before the single write):
 *   - only when \_OSI("Darwin") is true (native on macOS; the OpenCore
 *     _OSI->XOSI patch only applies to firmware tables, never to SSDTs
 *     added via ACPI->Add, so this call is not renamed);
 *   - only when the host bridge reports MCHBAR enabled (\_SB.PC00.MHEN == 1) and
 *     \_SB.PC00.MHBR != 0, i.e. CPWR/GMHB() really points at MCHBAR;
 *   - only when the current raw PL1 is >= the target and <= 0x0BB8 (375 W at
 *     1/8 W units): the limit is only ever lowered, never raised, and an
 *     unreadable/implausible register (0, 0x7FFF, locked) is left untouched.
 * No PL2, no voltage, no fan/EC access. OEM table ID "ThermL1", OEM ID "ZPSS"
 * (self-made table, same convention as the other SSDTs in this kit).
 */
DefinitionBlock ("", "SSDT", 2, "ZPSS", "ThermL1", 0x00001000)
{
    External (\PPL1, FieldUnitObj)
    External (\PL1E, FieldUnitObj)
    External (\CLP1, FieldUnitObj)
    External (\_SB.PC00.MHEN, FieldUnitObj)
    External (\_SB.PC00.MHBR, FieldUnitObj)

    Scope (\_SB)
    {
        Device (ZTHM)
        {
            Name (_HID, "ZPSS0001")
            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Else
                {
                    Return (Zero)
                }
            }
            Method (_INI, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    If (((\_SB.PC00.MHEN == One) && (\_SB.PC00.MHBR != Zero)))
                    {
                        Local0 = \PPL1
                        If (((Local0 >= 0x118) && (Local0 <= 0x0BB8)))
                        {
                            \PPL1 = 0x118
                            \PL1E = One
                            \CLP1 = One
                        }
                    }
                }
            }
        }
    }
}
