/*
 * Test harness for SSDT-PL1 in ACPICA acpiexec (user-space ACPI interpreter).
 * Not shipped in any EFI. It only exists to exercise \_SB.ZTHM._INI against the
 * simulated CPWR/HBUS fields of the real OEM DSDT.
 *
 * TINI(Arg0=PPL1, Arg1=MHEN, Arg2=MHBR, Arg3=unused) sets the initial values,
 * clears PL1E/CLP1, calls \_SB.ZTHM._INI() and returns {PPL1, PL1E, CLP1}.
 */
DefinitionBlock ("", "SSDT", 2, "TEST", "PL1Tst", 0x00000001)
{
    External (\PPL1, FieldUnitObj)
    External (\PL1E, FieldUnitObj)
    External (\CLP1, FieldUnitObj)
    External (\_SB.PC00.MHEN, FieldUnitObj)
    External (\_SB.PC00.MHBR, FieldUnitObj)
    External (\_SB.ZTHM, DeviceObj)
    External (\_SB.ZTHM._INI, MethodObj)

    Method (TINI, 4, Serialized)
    {
        \_SB.PC00.MHEN = Arg1
        \_SB.PC00.MHBR = Arg2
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
}
