/*
 * Test harness for SSDT-PL1 and SSDT-PL2 in ACPICA acpiexec (user-space ACPI interpreter).
 * Not shipped in any EFI. It only exists to exercise \_SB.ZTHM._INI and \_SB.ZTH2._INI
 * against the simulated CPWR/HBUS fields of the real OEM DSDT.
 *
 * TINI (Arg0=PPL1, Arg1=MHEN, Arg2=MHBR, Arg3=PWRU) sets the initial values, clears
 * PL1E/CLP1, calls \_SB.ZTHM._INI() and returns {PPL1, PL1E, CLP1}.
 * TP2I(Arg0=PL2 dword, Arg1=MHEN, Arg2=MHBR, Arg3=PWRU) sets the PL2 dword (and the
 * same shared fields), calls \_SB.ZTH2._INI() and returns {PL2 dword}.
 * TNOW/TP2N read the values back; TSTA returns {ZTHM._STA, ZTH2._STA}.
 */
DefinitionBlock ("", "SSDT", 2, "TEST", "PL12Tst", 0x00000001)
{
    External (\PWRU, FieldUnitObj)
    External (\PPL1, FieldUnitObj)
    External (\PL1E, FieldUnitObj)
    External (\CLP1, FieldUnitObj)
    External (\_SB.PC00.MHEN, FieldUnitObj)
    External (\_SB.PC00.MHBR, FieldUnitObj)
    External (\_SB.ZTHM, DeviceObj)
    External (\_SB.ZTHM._INI, MethodObj)
    External (\_SB.ZTHM._STA, MethodObj)
    External (\_SB.ZTH2, DeviceObj)
    External (\_SB.ZTH2._INI, MethodObj)
    External (\_SB.ZTH2._STA, MethodObj)
    External (\_SB.ZTH2.ZPLD, FieldUnitObj)

    Method (TINI, 4, Serialized)
    {
        \_SB.PC00.MHEN = Arg1
        \_SB.PC00.MHBR = Arg2
        \PWRU = Arg3
        \PPL1 = Arg0
        \PL1E = Zero
        \CLP1 = Zero
        \_SB.ZTHM._INI ()
        Return (Package (0x03) { \PPL1, \PL1E, \CLP1 })
    }

    Method (TNOW, 0, NotSerialized)
    {
        Return (Package (0x03) { \PPL1, \PL1E, \CLP1 })
    }

    Method (TP2I, 4, Serialized)
    {
        \_SB.PC00.MHEN = Arg1
        \_SB.PC00.MHBR = Arg2
        \PWRU = Arg3
        \_SB.ZTH2.ZPLD = Arg0
        \_SB.ZTH2._INI ()
        Return (Package (0x01) { \_SB.ZTH2.ZPLD })
    }

    Method (TP2N, 0, NotSerialized)
    {
        Return (Package (0x01) { \_SB.ZTH2.ZPLD })
    }

    Method (TSTA, 0, NotSerialized)
    {
        Name (PK, Package (0x02) { Zero, Zero })
        PK [Zero] = \_SB.ZTHM._STA ()
        PK [One] = \_SB.ZTH2._STA ()
        Return (PK)
    }
}
