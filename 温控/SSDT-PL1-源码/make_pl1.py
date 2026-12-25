# Generate SSDT-PL1<W>.dsl variants for TIMI A34R (Tiger Lake-H35).
# Usage: python -I -X utf8 make_pl1.py <outdir>
import sys, os

TEMPLATE = r'''/*
 * SSDT-PL1-%(w)dW: cap CPU package PL1 (long-duration power limit) at %(w)d W on Darwin only.
 * Target: TIMI A34R / TM2129-02N, i7-11390H (Tiger Lake-H35).
 *
 * Source of the register layout: OEM DSDT (XMCC XMCC2129), root scope:
 *   OperationRegion (CPWR, SystemMemory, \_SB.PC00.GMHB () + 0x5000, 0x1000)
 *   Field (CPWR, ByteAcc, NoLock, Preserve) {
 *       Offset (0x938), PWRU, 4,
 *       Offset (0x9A0), PPL1, 15, PL1E, 1, CLP1, 1 }
 *   -> PL1 is at MCHBAR + 0x59A0 with the same bit layout as MSR 0x610 bits 16:0:
 *      bits 14:0 = limit, bit 15 = enable, bit 16 = clamp.
 *   -> PWRU is the RAPL power-unit exponent n (unit = 1/2^n W; the low nibble of
 *      MCHBAR + 0x5938 mirrors MSR 0x606[3:0]); the raw limit is watts << n.
 *      On Tiger Lake n = 3 (1/8 W): %(w)d W = %(raw)d (0x%(rawx)s).
 *
 * Guards (all read-only checks happen before the write):
 *   - only when \_OSI("Darwin") is true (native on macOS; the OpenCore
 *     _OSI->XOSI patch only applies to firmware tables, never to SSDTs
 *     added via ACPI->Add, so this call is not renamed);
 *   - only when the host bridge reports MCHBAR enabled (\_SB.PC00.MHEN == 1) and
 *     \_SB.PC00.MHBR != 0, i.e. CPWR/GMHB() really points at MCHBAR;
 *   - only when \PWRU is 1..6 (a known power unit; otherwise nothing is written);
 *   - only when the current raw PL1 is 0 (no limit configured) or between the
 *     target and 375 W << n (only ever lowered, never raised; 0x7FFF and other
 *     implausible values are left untouched).
 * No PL2 (that is SSDT-PL2), no voltage, no fan/EC access. OEM table ID "ThermL1",
 * OEM ID "ZPSS" (self-made table, same convention as the other SSDTs in this kit).
 */
DefinitionBlock ("", "SSDT", 2, "ZPSS", "ThermL1", 0x00001000)
{
    External (\PWRU, FieldUnitObj)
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
                        Local0 = \PWRU
                        If (((Local0 >= One) && (Local0 <= 0x06)))
                        {
                            Local1 = (%(w)d << Local0)
                            Local2 = (0x0177 << Local0)
                            Local3 = \PPL1
                            If (((Local3 == Zero) || ((Local3 >= Local1) && (Local3 <= Local2))))
                            {
                                \PPL1 = Local1
                                \PL1E = One
                                \CLP1 = One
                            }
                        }
                    }
                }
            }
        }
    }
}
'''

def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for w in (15, 20, 25, 30, 35):
        raw = w * 8
        txt = TEMPLATE % dict(w=w, raw=raw, rawx="%X" % raw)
        p = os.path.join(out, "SSDT-PL1-%dW.dsl" % w)
        with open(p, "w", encoding="ascii", newline="\n") as f:
            f.write(txt)
        print(p)

main()
