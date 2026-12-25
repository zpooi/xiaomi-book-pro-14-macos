# Generate SSDT-PL2<W>.dsl variants for TIMI A34R (Tiger Lake-H35).
# Usage: python -I -X utf8 make_pl2.py <outdir>
import sys, os

TEMPLATE = r'''/*
 * SSDT-PL2-%(w)dW: cap CPU package PL2 (short-term power limit) at %(w)d W on Darwin only.
 * Target: TIMI A34R / TM2129-02N, i7-11390H (Tiger Lake-H35).
 *
 * Register layout:
 *   MCHBAR + 0x59A0 is the 64-bit RAPL package power-limit register mirrored from
 *   MSR 0x610: low dword (MCHBAR + 0x59A0) = PL1, high dword (MCHBAR + 0x59A4) = PL2.
 *   PL2 dword bits: 14:0 = limit, 15 = enable, 16 = clamp, 23:17 = time window
 *   (Y 5 bits + F 2 bits), 31 = lock (bit 63 of the 64-bit register).
 *   The OEM DSDT's CPWR field only declares PL1 at 0x9A0; no OEM table declares
 *   PL2. Linux drivers/powercap/intel_rapl_msr.c defines POWER_LIMIT2_MASK
 *   GENMASK(46,32), POWER_LIMIT2_ENABLE BIT(47), POWER_LIMIT2_CLAMP BIT(48),
 *   TIME_WINDOW2_MASK GENMASK(55,49), POWER_HIGH_LOCK BIT(63);
 *   horshack-dpreview/setPL reads/writes the same 64-bit register at 0x59A0 and
 *   treats high-dword bit 31 as the lock; JulioNectar XE-PM (kern_xepm.cpp)
 *   maps mch+0x5000 and writes 0x9A0/0x9A4 on Tiger Lake-generation hardware.
 *   PWRU (MCHBAR + 0x5938 bits 3:0, OEM DSDT field at CPWR offset 0x938) is the
 *   power-unit exponent n (unit = 1/2^n W, mirrors MSR 0x606[3:0]); the raw limit
 *   is watts << n. On Tiger Lake n = 3 (1/8 W): %(w)d W = %(raw)d (0x%(rawx)s).
 *
 * Guards (all read-only checks happen before the write):
 *   - only when \_OSI("Darwin") is true (native on macOS; the OpenCore
 *     _OSI->XOSI patch only applies to firmware tables, never to SSDTs
 *     added via ACPI->Add, so this call is not renamed);
 *   - only when the host bridge reports MCHBAR enabled (\_SB.PC00.MHEN == 1) and
 *     \_SB.PC00.MHBR != 0;
 *   - only when \PWRU is 1..6;
 *   - only when the lock bit (bit 31 of the PL2 dword) is clear;
 *   - only when the current PL2 limit is 0 (no limit configured) or between the
 *     target and 375 W << n (only ever lowered, never raised).
 * The whole PL2 dword is read and written back with bits 31:17 (time window and
 * lock) unchanged; only the limit, enable and clamp bits are set.
 * No PL1 (that is SSDT-PL1), no voltage, no fan/EC access. OEM table ID "ThermL2",
 * OEM ID "ZPSS" (self-made table, same convention as the other SSDTs in this kit).
 */
DefinitionBlock ("", "SSDT", 2, "ZPSS", "ThermL2", 0x00001000)
{
    External (\PWRU, FieldUnitObj)
    External (\_SB.PC00.MHEN, FieldUnitObj)
    External (\_SB.PC00.MHBR, FieldUnitObj)

    Scope (\_SB)
    {
        Device (ZTH2)
        {
            Name (_HID, "ZPSS0002")
            OperationRegion (ZPLR, SystemMemory, ((\_SB.PC00.MHBR << 0x0F) + 0x59A4), 0x04)
            Field (ZPLR, DWordAcc, NoLock, Preserve)
            {
                ZPLD,   32
            }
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
                            Local3 = ZPLD
                            Local4 = (Local3 & 0x7FFF)
                            If ((((Local3 & 0x80000000) == Zero) && ((Local4 == Zero) || ((Local4 >= Local1) && (Local4 <= Local2)))))
                            {
                                ZPLD = (((Local3 & 0xFFFF0000) | 0x00018000) | Local1)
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
    for w in (25, 30, 35, 40, 45, 50):
        raw = w * 8
        txt = TEMPLATE % dict(w=w, raw=raw, rawx="%X" % raw)
        p = os.path.join(out, "SSDT-PL2-%dW.dsl" % w)
        with open(p, "w", encoding="ascii", newline="\n") as f:
            f.write(txt)
        print(p)

main()
