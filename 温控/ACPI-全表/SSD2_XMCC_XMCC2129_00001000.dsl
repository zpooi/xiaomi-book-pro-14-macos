/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20260408 (32-bit version)
 * Copyright (c) 2000 - 2026 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of SSD2_XMCC_XMCC2129_00001000.aml
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x00003C73 (15475)
 *     Revision         0x02
 *     Checksum         0xD2
 *     OEM ID           "XMCC"
 *     OEM Table ID     "XMCC2129"
 *     OEM Revision     0x00001000 (4096)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20160422 (538313762)
 */
DefinitionBlock ("", "SSDT", 2, "XMCC", "XMCC2129", 0x00001000)
{
    External (_SB_.AAC0, FieldUnitObj)
    External (_SB_.ACRT, FieldUnitObj)
    External (_SB_.APSV, FieldUnitObj)
    External (_SB_.CBMI, FieldUnitObj)
    External (_SB_.CFGD, FieldUnitObj)
    External (_SB_.CLVL, FieldUnitObj)
    External (_SB_.CPPC, FieldUnitObj)
    External (_SB_.CTC0, FieldUnitObj)
    External (_SB_.CTC1, FieldUnitObj)
    External (_SB_.CTC2, FieldUnitObj)
    External (_SB_.OSCP, IntObj)
    External (_SB_.PAGD, DeviceObj)
    External (_SB_.PAGD._PUR, PkgObj)
    External (_SB_.PAGD._STA, MethodObj)    // 0 Arguments
    External (_SB_.PC00, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.AT01, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT02, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT03, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT04, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT05, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT11, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT12, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT13, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT14, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.AT15, MethodObj)    // 2 Arguments
    External (_SB_.PC00.LPCB.EC0_.MACS, FieldUnitObj)
    External (_SB_.PC00.LPCB.EC0_.TMP1, MethodObj)    // 0 Arguments
    External (_SB_.PC00.LPCB.EC0_.TMP2, MethodObj)    // 0 Arguments
    External (_SB_.PC00.LPCB.EC0_.TMP3, MethodObj)    // 0 Arguments
    External (_SB_.PC00.LPCB.EC0_.TMP4, MethodObj)    // 0 Arguments
    External (_SB_.PC00.LPCB.EC0_.TMP5, MethodObj)    // 0 Arguments
    External (_SB_.PC00.LPCB.H_EC.CMPP, FieldUnitObj)
    External (_SB_.PC00.LPCB.H_EC.RBHF, FieldUnitObj)
    External (_SB_.PC00.LPCB.H_EC.VBNL, FieldUnitObj)
    External (_SB_.PC00.MHBR, FieldUnitObj)
    External (_SB_.PC00.TCPU, DeviceObj)
    External (_SB_.PL10, FieldUnitObj)
    External (_SB_.PL11, FieldUnitObj)
    External (_SB_.PL12, FieldUnitObj)
    External (_SB_.PL20, FieldUnitObj)
    External (_SB_.PL21, FieldUnitObj)
    External (_SB_.PL22, FieldUnitObj)
    External (_SB_.PLW0, FieldUnitObj)
    External (_SB_.PLW1, FieldUnitObj)
    External (_SB_.PLW2, FieldUnitObj)
    External (_SB_.PR00, ProcessorObj)
    External (_SB_.PR00._PSS, MethodObj)    // 0 Arguments
    External (_SB_.PR00._TPC, IntObj)
    External (_SB_.PR00._TSD, MethodObj)    // 0 Arguments
    External (_SB_.PR00._TSS, MethodObj)    // 0 Arguments
    External (_SB_.PR00.LPSS, PkgObj)
    External (_SB_.PR00.TPSS, PkgObj)
    External (_SB_.PR00.TSMC, PkgObj)
    External (_SB_.PR00.TSMF, PkgObj)
    External (_SB_.PR01, ProcessorObj)
    External (_SB_.PR02, ProcessorObj)
    External (_SB_.PR03, ProcessorObj)
    External (_SB_.PR04, ProcessorObj)
    External (_SB_.PR05, ProcessorObj)
    External (_SB_.PR06, ProcessorObj)
    External (_SB_.PR07, ProcessorObj)
    External (_SB_.PR08, ProcessorObj)
    External (_SB_.PR09, ProcessorObj)
    External (_SB_.PR10, ProcessorObj)
    External (_SB_.PR11, ProcessorObj)
    External (_SB_.PR12, ProcessorObj)
    External (_SB_.PR13, ProcessorObj)
    External (_SB_.PR14, ProcessorObj)
    External (_SB_.PR15, ProcessorObj)
    External (_SB_.SLPB, DeviceObj)
    External (_SB_.TAR0, FieldUnitObj)
    External (_SB_.TAR1, FieldUnitObj)
    External (_SB_.TAR2, FieldUnitObj)
    External (_TZ_.ETMD, IntObj)
    External (_TZ_.TZ00, ThermalZoneObj)
    External (ACTT, IntObj)
    External (ATPC, IntObj)
    External (BATR, IntObj)
    External (CHGE, IntObj)
    External (CRTT, IntObj)
    External (DCFE, IntObj)
    External (DPTF, IntObj)
    External (ECON, IntObj)
    External (FND1, IntObj)
    External (HIDW, MethodObj)    // 4 Arguments
    External (HIWC, MethodObj)    // 1 Arguments
    External (IN34, IntObj)
    External (IPCS, MethodObj)    // 7 Arguments
    External (ODV0, IntObj)
    External (ODV1, IntObj)
    External (ODV2, IntObj)
    External (ODV3, IntObj)
    External (ODV4, IntObj)
    External (ODV5, IntObj)
    External (PCHE, FieldUnitObj)
    External (PF00, IntObj)
    External (PNHM, IntObj)
    External (PPPR, IntObj)
    External (PPSZ, IntObj)
    External (PSVT, IntObj)
    External (PTPC, IntObj)
    External (PWRE, IntObj)
    External (PWRS, IntObj)
    External (S1DE, IntObj)
    External (S2DE, IntObj)
    External (S3DE, IntObj)
    External (S4DE, IntObj)
    External (S5DE, IntObj)
    External (SADE, IntObj)
    External (SSP2, IntObj)
    External (SSP3, IntObj)
    External (SSP4, IntObj)
    External (SSP5, IntObj)
    External (TCNT, IntObj)
    External (TSOD, IntObj)

    Scope (\_SB)
    {
        Device (IETM)
        {
            Name (_HID, "INTC1040")  // _HID: Hardware ID
            Method (_DSM, 4, Serialized)  // _DSM: Device-Specific Method
            {
                If (CondRefOf (HIWC))
                {
                    If (HIWC (Arg0))
                    {
                        If (CondRefOf (HIDW))
                        {
                            Return (HIDW (Arg0, Arg1, Arg2, Arg3))
                        }
                    }
                }

                Return (Buffer (One)
                {
                     0x00                                             // .
                })
            }

            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If (((\DPTF == One) && (\IN34 == One)))
                {
                    Return (0x0F)
                }
                Else
                {
                    Return (Zero)
                }
            }

            Name (PTRP, Zero)
            Name (PSEM, Zero)
            Name (ATRP, Zero)
            Name (ASEM, Zero)
            Name (YTRP, Zero)
            Name (YSEM, Zero)
            Method (_OSC, 4, Serialized)  // _OSC: Operating System Capabilities
            {
                CreateDWordField (Arg3, Zero, STS1)
                CreateDWordField (Arg3, 0x04, CAP1)
                If ((Arg1 != One))
                {
                    STS1 &= 0xFFFFFF00
                    STS1 |= 0x0A
                    Return (Arg3)
                }

                If ((Arg2 != 0x02))
                {
                    STS1 &= 0xFFFFFF00
                    STS1 |= 0x02
                    Return (Arg3)
                }

                If (CondRefOf (\_SB.APSV))
                {
                    If ((PSEM == Zero))
                    {
                        PSEM = One
                        PTRP = \_SB.APSV /* External reference */
                    }
                }

                If (CondRefOf (\_SB.AAC0))
                {
                    If ((ASEM == Zero))
                    {
                        ASEM = One
                        ATRP = \_SB.AAC0 /* External reference */
                    }
                }

                If (CondRefOf (\_SB.ACRT))
                {
                    If ((YSEM == Zero))
                    {
                        YSEM = One
                        YTRP = \_SB.ACRT /* External reference */
                    }
                }

                If ((Arg0 == ToUUID ("b23ba85d-c8b7-3542-88de-8de2ffcfd698") /* Unknown UUID */))
                {
                    If (~(STS1 & One))
                    {
                        If ((CAP1 & One))
                        {
                            If ((CAP1 & 0x02))
                            {
                                \_SB.AAC0 = 0x6E
                                \_TZ.ETMD = Zero
                            }
                            Else
                            {
                                \_SB.AAC0 = ATRP /* \_SB_.IETM.ATRP */
                                \_TZ.ETMD = One
                            }

                            If ((CAP1 & 0x04))
                            {
                                \_SB.APSV = 0x6E
                            }
                            Else
                            {
                                \_SB.APSV = PTRP /* \_SB_.IETM.PTRP */
                            }

                            If ((CAP1 & 0x08))
                            {
                                \_SB.ACRT = 0xD2
                            }
                            Else
                            {
                                \_SB.ACRT = YTRP /* \_SB_.IETM.YTRP */
                            }
                        }
                        Else
                        {
                            \_SB.ACRT = YTRP /* \_SB_.IETM.YTRP */
                            \_SB.APSV = PTRP /* \_SB_.IETM.PTRP */
                            \_SB.AAC0 = ATRP /* \_SB_.IETM.ATRP */
                            \_TZ.ETMD = One
                        }

                        If (CondRefOf (\_TZ.TZ00))
                        {
                            Notify (\_TZ.TZ00, 0x81) // Information Change
                        }
                    }

                    Return (Arg3)
                }

                Return (Arg3)
            }

            Method (DCFG, 0, NotSerialized)
            {
                Return (\DCFE) /* External reference */
            }

            Name (ODVX, Package (0x06)
            {
                Zero, 
                Zero, 
                Zero, 
                Zero, 
                Zero, 
                Zero
            })
            Method (ODVP, 0, Serialized)
            {
                ODVX [Zero] = \ODV0 /* External reference */
                ODVX [One] = \ODV1 /* External reference */
                ODVX [0x02] = \ODV2 /* External reference */
                ODVX [0x03] = \ODV3 /* External reference */
                ODVX [0x04] = \ODV4 /* External reference */
                ODVX [0x05] = \ODV5 /* External reference */
                Return (ODVX) /* \_SB_.IETM.ODVX */
            }
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Device (TFN1)
        {
            Name (_HID, "INTC1044")  // _HID: Hardware ID
            Name (_UID, "TFN1")  // _UID: Unique ID
            Name (_STR, Unicode ("Fan 1"))  // _STR: Description String
            Name (PTYP, 0x04)
            Name (FON, One)
            Name (PFLG, Zero)
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((FND1 == One))
                {
                    Return (0x0F)
                }
                Else
                {
                    Return (Zero)
                }
            }

            Method (_FIF, 0, NotSerialized)  // _FIF: Fan Information
            {
                Return (Package (0x04)
                {
                    Zero, 
                    One, 
                    0x02, 
                    Zero
                })
            }

            Method (_FPS, 0, NotSerialized)  // _FPS: Fan Performance States
            {
                Return (Package (0x0D)
                {
                    Zero, 
                    Package (0x05)
                    {
                        0x64, 
                        0xFFFFFFFF, 
                        0x2EE0, 
                        0x01F4, 
                        0x1388
                    }, 

                    Package (0x05)
                    {
                        0x5F, 
                        0xFFFFFFFF, 
                        0x2D50, 
                        0x01DB, 
                        0x128E
                    }, 

                    Package (0x05)
                    {
                        0x5A, 
                        0xFFFFFFFF, 
                        0x2BC0, 
                        0x01C2, 
                        0x1194
                    }, 

                    Package (0x05)
                    {
                        0x55, 
                        0xFFFFFFFF, 
                        0x2904, 
                        0x01A9, 
                        0x109A
                    }, 

                    Package (0x05)
                    {
                        0x50, 
                        0xFFFFFFFF, 
                        0x2648, 
                        0x0190, 
                        0x0FA0
                    }, 

                    Package (0x05)
                    {
                        0x46, 
                        0xFFFFFFFF, 
                        0x2454, 
                        0x015E, 
                        0x0DAC
                    }, 

                    Package (0x05)
                    {
                        0x3C, 
                        0xFFFFFFFF, 
                        0x1CE8, 
                        0x012C, 
                        0x0BB8
                    }, 

                    Package (0x05)
                    {
                        0x32, 
                        0xFFFFFFFF, 
                        0x189C, 
                        0xFA, 
                        0x09C4
                    }, 

                    Package (0x05)
                    {
                        0x28, 
                        0xFFFFFFFF, 
                        0x13EC, 
                        0xC8, 
                        0x07D0
                    }, 

                    Package (0x05)
                    {
                        0x1E, 
                        0xFFFFFFFF, 
                        0x0ED8, 
                        0x96, 
                        0x05DC
                    }, 

                    Package (0x05)
                    {
                        0x19, 
                        0xFFFFFFFF, 
                        0x0C80, 
                        0x7D, 
                        0x04E2
                    }, 

                    Package (0x05)
                    {
                        Zero, 
                        0xFFFFFFFF, 
                        Zero, 
                        Zero, 
                        Zero
                    }
                })
            }

            Method (_FSL, 1, Serialized)  // _FSL: Fan Set Level
            {
            }

            Name (TFST, Package (0x03)
            {
                Zero, 
                0xFFFFFFFF, 
                0xFFFFFFFF
            })
            Method (_FST, 0, Serialized)  // _FST: Fan Status
            {
                Return (TFST) /* \_SB_.PC00.LPCB.EC0_.TFN1.TFST */
            }
        }
    }

    If (CondRefOf (\_SB.PC00.LPCB.EC0))
    {
        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (CHRG)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "CHRG")  // _UID: Unique ID
                Name (_STR, Unicode ("Charger"))  // _STR: Description String
                Name (PTYP, 0x0B)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\CHGE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Name (PSSS, Zero)
                Name (PPS1, Package (0x08)
                {
                    Package (0x08)
                    {
                        0x64, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x0DAC, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x55, 
                        Zero, 
                        Zero, 
                        Zero, 
                        One, 
                        0x0BB8, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x47, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x02, 
                        0x09C4, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x39, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x03, 
                        0x07D0, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x2A, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x04, 
                        0x05DC, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x1C, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x05, 
                        0x03E8, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x0E, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x06, 
                        0x01F4, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x07, 
                        Zero, 
                        "MilliAmps", 
                        Zero
                    }
                })
                Name (PPS2, Package (0x0A)
                {
                    Package (0x08)
                    {
                        0x64, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x1194, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x58, 
                        Zero, 
                        Zero, 
                        Zero, 
                        One, 
                        0x0FA0, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x4D, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x02, 
                        0x0DAC, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x42, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x03, 
                        0x0BB8, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x37, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x04, 
                        0x09C4, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x2C, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x05, 
                        0x07D0, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x21, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x06, 
                        0x05DC, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x16, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x07, 
                        0x03E8, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        0x0B, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x08, 
                        0x01F4, 
                        "MilliAmps", 
                        Zero
                    }, 

                    Package (0x08)
                    {
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        0x09, 
                        Zero, 
                        "MilliAmps", 
                        Zero
                    }
                })
                Method (PPSS, 0, Serialized)
                {
                    Return (PPS1) /* \_SB_.PC00.LPCB.EC0_.CHRG.PPS1 */
                }

                Method (PCAL, 0, Serialized)
                {
                    PSSS = SizeOf (PPS1)
                }

                Method (PPPC, 0, NotSerialized)
                {
                    PCAL ()
                    If (\PWRS)
                    {
                        Return (Zero)
                    }
                    Else
                    {
                        Return ((PSSS - One))
                    }
                }

                Method (SPPC, 1, Serialized)
                {
                    PCAL ()
                }

                Method (PPDL, 0, NotSerialized)
                {
                    PCAL ()
                    Return ((PSSS - One))
                }
            }
        }

        Scope (\_SB)
        {
            Device (TPWR)
            {
                Name (_HID, "INTC1047")  // _HID: Hardware ID
                Name (_UID, "TPWR")  // _UID: Unique ID
                Name (_STR, Unicode ("Platform Power"))  // _STR: Description String
                Name (PTYP, 0x11)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\PWRE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (PSOC, 0, NotSerialized)
                {
                    Return (Zero)
                }

                Method (PSRC, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (ARTG, 0, NotSerialized)
                {
                    If (((PSRC () & 0x07) == One))
                    {
                        Return (0x00015F90)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (PROP, 0, NotSerialized)
                {
                    Return (0x61A8)
                }

                Method (AVOL, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (ACUR, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (AP01, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (AP02, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (AP10, 0, Serialized)
                {
                    Return (Zero)
                }

                Method (PBOK, 1, Serialized)
                {
                }

                Method (USPL, 1, Serialized)
                {
                }
            }
        }
    }

    Scope (\_SB)
    {
        Device (BAT1)
        {
            Name (_HID, "INTC1050")  // _HID: Hardware ID
            Name (_UID, "1")  // _UID: Unique ID
            Name (_STR, Unicode ("Battery 1 Participant"))  // _STR: Description String
            Name (PTYP, 0x0C)
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((\BATR == One))
                {
                    Return (0x0F)
                }
                Else
                {
                    Return (Zero)
                }
            }

            Method (PMAX, 0, Serialized)
            {
                Return (Zero)
            }

            Method (CTYP, 0, NotSerialized)
            {
                Return (0x03)
            }

            Method (PBSS, 0, NotSerialized)
            {
                Return (0x64)
            }

            Method (DPSP, 0, Serialized)
            {
                Return (\PPPR) /* External reference */
            }

            Method (RBHF, 0, NotSerialized)
            {
                Return (0xFFFFFFFF)
            }

            Method (VBNL, 0, NotSerialized)
            {
                Return (0xFFFFFFFF)
            }

            Method (CMPP, 0, NotSerialized)
            {
                Return (0xFFFFFFFF)
            }
        }
    }

    If (CondRefOf (\_SB.PC00.LPCB.EC0))
    {
        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (SEN1)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "SEN1")  // _UID: Unique ID
                Name (_STR, Unicode ("Thermistor PCH VR"))  // _STR: Description String
                Name (PTYP, 0x03)
                Name (CTYP, Zero)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\S1DE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (_TMP, 0, Serialized)  // _TMP: Temperature
                {
                    Return (\_SB.PC00.LPCB.EC0.TMP1 ())
                }

                Name (PATC, 0x02)
                Method (PAT0, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT01 (GTSH, Arg0)
                }

                Method (PAT1, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT11 (GTSH, Arg0)
                }

                Name (GTSH, 0x14)
                Name (LSTM, Zero)
                Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
                {
                    LSTM = Arg0
                    Notify (\_SB.PC00.LPCB.EC0.SEN1, 0x91) // Device-Specific
                }

                Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
                {
                    Return (0x0ADE)
                }

                Name (S1AC, 0x3C)
                Name (S1PV, 0x41)
                Name (S1CC, 0x50)
                Name (S1C3, 0x46)
                Name (S1HP, 0x4B)
                Name (SSP1, Zero)
                Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
                {
                    Return (SSP1) /* \_SB_.PC00.LPCB.EC0_.SEN1.SSP1 */
                }

                Method (_AC0, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
                {
                    Return (0xFFFFFFFF)
                }
            }
        }

        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (SEN2)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "SEN2")  // _UID: Unique ID
                Name (_STR, Unicode ("Thermistor GT VR"))  // _STR: Description String
                Name (PTYP, 0x03)
                Name (CTYP, Zero)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\S2DE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (_TMP, 0, Serialized)  // _TMP: Temperature
                {
                    Return (\_SB.PC00.LPCB.EC0.TMP2 ())
                }

                Name (PATC, 0x02)
                Method (PAT0, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT02 (GTSH, Arg0)
                }

                Method (PAT1, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT12 (GTSH, Arg0)
                }

                Name (GTSH, 0x14)
                Name (LSTM, Zero)
                Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
                {
                    LSTM = Arg0
                    Notify (\_SB.PC00.LPCB.EC0.SEN2, 0x91) // Device-Specific
                }

                Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
                {
                    Return (0x0ADE)
                }

                Name (S2AC, 0x3C)
                Name (S2A1, 0x32)
                Name (S2A2, 0x28)
                Name (S2PV, 0x41)
                Name (S2CC, 0x50)
                Name (S2C3, 0x46)
                Name (S2HP, 0x4B)
                Name (SSP2, Zero)
                Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
                {
                    Return (SSP2) /* \_SB_.PC00.LPCB.EC0_.SEN2.SSP2 */
                }

                Method (_AC0, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC1, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC2, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
                {
                    Return (0xFFFFFFFF)
                }
            }
        }

        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (SEN3)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "SEN3")  // _UID: Unique ID
                Name (_STR, Unicode ("Thermistor Ambient"))  // _STR: Description String
                Name (PTYP, 0x03)
                Name (CTYP, Zero)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\S3DE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (_TMP, 0, Serialized)  // _TMP: Temperature
                {
                    Return (\_SB.PC00.LPCB.EC0.TMP3 ())
                }

                Name (PATC, 0x02)
                Method (PAT0, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT03 (GTSH, Arg0)
                }

                Method (PAT1, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT13 (GTSH, Arg0)
                }

                Name (GTSH, 0x14)
                Name (LSTM, Zero)
                Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
                {
                    LSTM = Arg0
                    Notify (\_SB.PC00.LPCB.EC0.SEN3, 0x91) // Device-Specific
                }

                Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
                {
                    Return (0x0ADE)
                }

                Name (S3AC, 0x3C)
                Name (S3A1, 0x32)
                Name (S3A2, 0x28)
                Name (S3PV, 0x41)
                Name (S3CC, 0x50)
                Name (S3C3, 0x46)
                Name (S3HP, 0x4B)
                Name (SSP3, Zero)
                Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
                {
                    Return (SSP3) /* \_SB_.PC00.LPCB.EC0_.SEN3.SSP3 */
                }

                Method (_AC3, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC4, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC5, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
                {
                    Return (0xFFFFFFFF)
                }
            }
        }

        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (SEN4)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "SEN4")  // _UID: Unique ID
                Name (_STR, Unicode ("Thermistor Battery Charger"))  // _STR: Description String
                Name (PTYP, 0x03)
                Name (CTYP, Zero)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\S4DE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (_TMP, 0, Serialized)  // _TMP: Temperature
                {
                    Return (\_SB.PC00.LPCB.EC0.TMP4 ())
                }

                Name (PATC, 0x02)
                Method (PAT0, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT04 (GTSH, Arg0)
                }

                Method (PAT1, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT14 (GTSH, Arg0)
                }

                Name (GTSH, 0x14)
                Name (LSTM, Zero)
                Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
                {
                    LSTM = Arg0
                    Notify (\_SB.PC00.LPCB.EC0.SEN4, 0x91) // Device-Specific
                }

                Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
                {
                    Return (0x0ADE)
                }

                Name (S4AC, 0x3C)
                Name (S4A1, 0x32)
                Name (S4A2, 0x28)
                Name (S4PV, 0x41)
                Name (S4CC, 0x50)
                Name (S4C3, 0x46)
                Name (S4HP, 0x4B)
                Name (SSP4, Zero)
                Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
                {
                    Return (SSP4) /* \_SB_.PC00.LPCB.EC0_.SEN4.SSP4 */
                }

                Method (_AC0, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC1, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC2, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
                {
                    Return (0xFFFFFFFF)
                }
            }
        }

        Scope (\_SB.PC00.LPCB.EC0)
        {
            Device (SEN5)
            {
                Name (_HID, "INTC1043")  // _HID: Hardware ID
                Name (_UID, "SEN5")  // _UID: Unique ID
                Name (_STR, Unicode ("Thermistor Memory"))  // _STR: Description String
                Name (PTYP, 0x03)
                Name (CTYP, Zero)
                Name (PFLG, Zero)
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If ((\S5DE == One))
                    {
                        Return (0x0F)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Method (_TMP, 0, Serialized)  // _TMP: Temperature
                {
                    Return (\_SB.PC00.LPCB.EC0.TMP5 ())
                }

                Name (PATC, 0x02)
                Method (PAT0, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT05 (GTSH, Arg0)
                }

                Method (PAT1, 1, Serialized)
                {
                    \_SB.PC00.LPCB.EC0.AT15 (GTSH, Arg0)
                }

                Name (GTSH, 0x14)
                Name (LSTM, Zero)
                Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
                {
                    LSTM = Arg0
                    Notify (\_SB.PC00.LPCB.EC0.SEN5, 0x91) // Device-Specific
                }

                Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
                {
                    Return (0x0ADE)
                }

                Name (S5AC, 0x3C)
                Name (S5A1, 0x32)
                Name (S5A2, 0x28)
                Name (S5PV, 0x41)
                Name (S5CC, 0x50)
                Name (S5C3, 0x46)
                Name (S5HP, 0x4B)
                Name (SSP5, Zero)
                Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
                {
                    Return (SSP5) /* \_SB_.PC00.LPCB.EC0_.SEN5.SSP5 */
                }

                Method (_AC0, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC1, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_AC2, 0, Serialized)  // _ACx: Active Cooling, x=0-9
                {
                    Return (0xFFFFFFFF)
                }

                Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
                {
                    Return (0xFFFFFFFF)
                }

                Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
                {
                    Return (0xFFFFFFFF)
                }
            }
        }
    }

    Scope (\_SB.IETM)
    {
        Name (TRT0, Package (0x00){})
        Method (_TRT, 0, NotSerialized)  // _TRT: Thermal Relationship Table
        {
            Return (TRT0) /* \_SB_.IETM.TRT0 */
        }
    }

    Scope (\_SB.IETM)
    {
        Name (PTTL, 0x14)
        Method (PSVT, 0, Serialized)
        {
            Return (Package (0x02)
            {
                0x02, 
                Package (0x0C)
                {
                    \_SB.PC00.TCPU, , 
                    \_SB.PC00.TCPU, , 
                    One, 
                    0xFA, 
                    0x0D68, 
                    0x09, 
                    0x00010000, 
                    0x3A98, 
                    0x96, 
                    0x0A, 
                    0x14, 
                    Zero
                }
            })
        }
    }

    Scope (\_SB.IETM)
    {
        Name (ART1, Package (0x01)
        {
            Zero
        })
        Name (ART0, Package (0x01)
        {
            Zero
        })
        Method (_ART, 0, NotSerialized)  // _ART: Active Cooling Relationship Table
        {
            Return (ART0) /* \_SB_.IETM.ART0 */
        }
    }

    Scope (\_SB.IETM)
    {
        Method (KTOC, 1, Serialized)
        {
            If ((Arg0 > 0x0AAC))
            {
                Return (((Arg0 - 0x0AAC) / 0x0A))
            }
            Else
            {
                Return (Zero)
            }
        }

        Method (CTOK, 1, Serialized)
        {
            Return (((Arg0 * 0x0A) + 0x0AAC))
        }

        Method (C10K, 1, Serialized)
        {
            Name (TMP1, Buffer (0x10)
            {
                 0x00                                             // .
            })
            CreateByteField (TMP1, Zero, TMPL)
            CreateByteField (TMP1, One, TMPH)
            Local0 = (Arg0 + 0x0AAC)
            TMPL = (Local0 & 0xFF)
            TMPH = ((Local0 & 0xFF00) >> 0x08)
            ToInteger (TMP1, Local1)
            Return (Local1)
        }

        Method (K10C, 1, Serialized)
        {
            If ((Arg0 > 0x0AAC))
            {
                Return ((Arg0 - 0x0AAC))
            }
            Else
            {
                Return (Zero)
            }
        }
    }

    Scope (\_SB.PC00.TCPU)
    {
        Name (PFLG, Zero)
        Method (_STA, 0, NotSerialized)  // _STA: Status
        {
            If ((\SADE == One))
            {
                Return (0x0F)
            }
            Else
            {
                Return (Zero)
            }
        }

        OperationRegion (CPWR, SystemMemory, ((MHBR << 0x0F) + 0x5000), 0x1000)
        Field (CPWR, ByteAcc, NoLock, Preserve)
        {
            Offset (0x930), 
            PTDP,   15, 
            Offset (0x932), 
            PMIN,   15, 
            Offset (0x934), 
            PMAX,   15, 
            Offset (0x936), 
            TMAX,   7, 
            Offset (0x938), 
            PWRU,   4, 
            Offset (0x939), 
            EGYU,   5, 
            Offset (0x93A), 
            TIMU,   4, 
            Offset (0x958), 
            Offset (0x95C), 
            LPMS,   1, 
            CTNL,   2, 
            Offset (0x978), 
            PCTP,   8, 
            Offset (0x998), 
            RP0C,   8, 
            RP1C,   8, 
            RPNC,   8, 
            Offset (0xF3C), 
            TRAT,   8, 
            Offset (0xF40), 
            PTD1,   15, 
            Offset (0xF42), 
            TRA1,   8, 
            Offset (0xF44), 
            PMX1,   15, 
            Offset (0xF46), 
            PMN1,   15, 
            Offset (0xF48), 
            PTD2,   15, 
            Offset (0xF4A), 
            TRA2,   8, 
            Offset (0xF4C), 
            PMX2,   15, 
            Offset (0xF4E), 
            PMN2,   15, 
            Offset (0xF50), 
            CTCL,   2, 
                ,   29, 
            CLCK,   1, 
            MNTR,   8
        }

        Name (XPCC, Zero)
        Method (PPCC, 0, Serialized)
        {
            If ((\ODV0 == One))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x61A8, 
                        0x88B8, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            If ((\ODV0 == 0x02))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x88B8, 
                        0x88B8, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            If ((\ODV0 == 0x03))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x3A98, 
                        0x3A98, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            If ((\ODV0 == 0x0B))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x2904, 
                        0x88B8, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            If ((\ODV0 == 0x0C))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x2904, 
                        0x88B8, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            If ((\ODV0 == 0x0D))
            {
                Return (Package (0x03)
                {
                    0x02, 
                    Package (0x06)
                    {
                        Zero, 
                        0x2904, 
                        0x3A98, 
                        0xBB80, 
                        0xBB80, 
                        0x01F4
                    }, 

                    Package (0x06)
                    {
                        One, 
                        0xFA00, 
                        0xFA00, 
                        Zero, 
                        Zero, 
                        0x01F4
                    }
                })
            }

            Return (Package (0x03)
            {
                0x02, 
                Package (0x06)
                {
                    Zero, 
                    0x2904, 
                    0x88B8, 
                    0xBB80, 
                    0xBB80, 
                    0x01F4
                }, 

                Package (0x06)
                {
                    One, 
                    0xFA00, 
                    0xFA00, 
                    Zero, 
                    Zero, 
                    0x01F4
                }
            })
        }

        Name (NPCC, Package (0x03)
        {
            0x02, 
            Package (0x06)
            {
                Zero, 
                0x88B8, 
                0xAFC8, 
                0x6D60, 
                0x7D00, 
                0x03E8
            }, 

            Package (0x06)
            {
                One, 
                0xDBBA, 
                0xDBBA, 
                Zero, 
                Zero, 
                0x03E8
            }
        })
        Method (CPNU, 2, Serialized)
        {
            Name (CNVT, Zero)
            Name (PPUU, Zero)
            Name (RMDR, Zero)
            If ((PWRU == Zero))
            {
                PPUU = One
            }
            Else
            {
                PPUU = (PWRU-- << 0x02)
            }

            Divide (Arg0, PPUU, RMDR, CNVT) /* \_SB_.PC00.TCPU.CPNU.CNVT */
            If ((Arg1 == Zero))
            {
                Return (CNVT) /* \_SB_.PC00.TCPU.CPNU.CNVT */
            }
            Else
            {
                CNVT *= 0x03E8
                RMDR *= 0x03E8
                RMDR /= PPUU
                CNVT += RMDR /* \_SB_.PC00.TCPU.CPNU.RMDR */
                Return (CNVT) /* \_SB_.PC00.TCPU.CPNU.CNVT */
            }
        }

        Method (CPL0, 0, NotSerialized)
        {
            \_SB.PC00.TCPU.NPCC [Zero] = 0x02
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [Zero] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [One] = 0x7D
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x02] = CPNU (\_SB.PL10, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x03] = (\_SB.PLW0 * 0x03E8)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x04] = ((\_SB.PLW0 * 0x03E8
                ) + 0x0FA0)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x05] = PPSZ /* External reference */
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [Zero] = One
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [One] = CPNU (\_SB.PL20, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x02] = CPNU (\_SB.PL20, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x03] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x04] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x05] = PPSZ /* External reference */
        }

        Method (CPL1, 0, NotSerialized)
        {
            \_SB.PC00.TCPU.NPCC [Zero] = 0x02
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [Zero] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [One] = 0x7D
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x02] = CPNU (\_SB.PL11, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x03] = (\_SB.PLW1 * 0x03E8)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x04] = ((\_SB.PLW1 * 0x03E8
                ) + 0x0FA0)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x05] = PPSZ /* External reference */
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [Zero] = One
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [One] = CPNU (\_SB.PL21, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x02] = CPNU (\_SB.PL21, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x03] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x04] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x05] = PPSZ /* External reference */
        }

        Method (CPL2, 0, NotSerialized)
        {
            \_SB.PC00.TCPU.NPCC [Zero] = 0x02
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [Zero] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [One] = 0x7D
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x02] = CPNU (\_SB.PL12, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x03] = (\_SB.PLW2 * 0x03E8)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x04] = ((\_SB.PLW2 * 0x03E8
                ) + 0x0FA0)
            DerefOf (\_SB.PC00.TCPU.NPCC [One]) [0x05] = PPSZ /* External reference */
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [Zero] = One
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [One] = CPNU (\_SB.PL22, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x02] = CPNU (\_SB.PL22, One)
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x03] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x04] = Zero
            DerefOf (\_SB.PC00.TCPU.NPCC [0x02]) [0x05] = PPSZ /* External reference */
        }

        Name (LSTM, Zero)
        Name (_PPC, Zero)  // _PPC: Performance Present Capabilities
        Method (SPPC, 1, Serialized)
        {
            If (CondRefOf (\_SB.CPPC))
            {
                \_SB.CPPC = Arg0
            }

            Switch (ToInteger (\TCNT))
            {
                Case (0x10)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                    Notify (\_SB.PR07, 0x80) // Status Change
                    Notify (\_SB.PR08, 0x80) // Status Change
                    Notify (\_SB.PR09, 0x80) // Status Change
                    Notify (\_SB.PR10, 0x80) // Status Change
                    Notify (\_SB.PR11, 0x80) // Status Change
                    Notify (\_SB.PR12, 0x80) // Status Change
                    Notify (\_SB.PR13, 0x80) // Status Change
                    Notify (\_SB.PR14, 0x80) // Status Change
                    Notify (\_SB.PR15, 0x80) // Status Change
                }
                Case (0x0E)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                    Notify (\_SB.PR07, 0x80) // Status Change
                    Notify (\_SB.PR08, 0x80) // Status Change
                    Notify (\_SB.PR09, 0x80) // Status Change
                    Notify (\_SB.PR10, 0x80) // Status Change
                    Notify (\_SB.PR11, 0x80) // Status Change
                    Notify (\_SB.PR12, 0x80) // Status Change
                    Notify (\_SB.PR13, 0x80) // Status Change
                }
                Case (0x0C)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                    Notify (\_SB.PR07, 0x80) // Status Change
                    Notify (\_SB.PR08, 0x80) // Status Change
                    Notify (\_SB.PR09, 0x80) // Status Change
                    Notify (\_SB.PR10, 0x80) // Status Change
                    Notify (\_SB.PR11, 0x80) // Status Change
                }
                Case (0x0A)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                    Notify (\_SB.PR07, 0x80) // Status Change
                    Notify (\_SB.PR08, 0x80) // Status Change
                    Notify (\_SB.PR09, 0x80) // Status Change
                }
                Case (0x08)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                    Notify (\_SB.PR07, 0x80) // Status Change
                }
                Case (0x07)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                    Notify (\_SB.PR06, 0x80) // Status Change
                }
                Case (0x06)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                    Notify (\_SB.PR05, 0x80) // Status Change
                }
                Case (0x05)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                    Notify (\_SB.PR04, 0x80) // Status Change
                }
                Case (0x04)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                    Notify (\_SB.PR03, 0x80) // Status Change
                }
                Case (0x03)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                    Notify (\_SB.PR02, 0x80) // Status Change
                }
                Case (0x02)
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                    Notify (\_SB.PR01, 0x80) // Status Change
                }
                Default
                {
                    Notify (\_SB.PR00, 0x80) // Status Change
                }

            }
        }

        Method (SPUR, 1, NotSerialized)
        {
            If ((Arg0 <= \TCNT))
            {
                If ((\_SB.PAGD._STA () == 0x0F))
                {
                    \_SB.PAGD._PUR [One] = Arg0
                    Notify (\_SB.PAGD, 0x80) // Status Change
                }
            }
        }

        Method (PCCC, 0, Serialized)
        {
            PCCX [Zero] = One
            Switch (ToInteger (CPNU (PTDP, Zero)))
            {
                Case (0x39)
                {
                    DerefOf (PCCX [One]) [Zero] = 0xA7F8
                    DerefOf (PCCX [One]) [One] = 0x00017318
                }
                Case (0x2F)
                {
                    DerefOf (PCCX [One]) [Zero] = 0x9858
                    DerefOf (PCCX [One]) [One] = 0x00014C08
                }
                Case (0x25)
                {
                    DerefOf (PCCX [One]) [Zero] = 0x7148
                    DerefOf (PCCX [One]) [One] = 0xD6D8
                }
                Case (0x19)
                {
                    DerefOf (PCCX [One]) [Zero] = 0x3E80
                    DerefOf (PCCX [One]) [One] = 0x7D00
                }
                Case (0x0F)
                {
                    DerefOf (PCCX [One]) [Zero] = 0x36B0
                    DerefOf (PCCX [One]) [One] = 0x7D00
                }
                Case (0x0B)
                {
                    DerefOf (PCCX [One]) [Zero] = 0x36B0
                    DerefOf (PCCX [One]) [One] = 0x61A8
                }
                Default
                {
                    DerefOf (PCCX [One]) [Zero] = 0xFF
                    DerefOf (PCCX [One]) [One] = 0xFF
                }

            }

            Return (PCCX) /* \_SB_.PC00.TCPU.PCCX */
        }

        Name (PCCX, Package (0x02)
        {
            0x80000000, 
            Package (0x02)
            {
                0x80000000, 
                0x80000000
            }
        })
        Name (KEFF, Package (0x1E)
        {
            Package (0x02)
            {
                0x01BC, 
                Zero
            }, 

            Package (0x02)
            {
                0x01CF, 
                0x27
            }, 

            Package (0x02)
            {
                0x01E1, 
                0x4B
            }, 

            Package (0x02)
            {
                0x01F3, 
                0x6C
            }, 

            Package (0x02)
            {
                0x0206, 
                0x8B
            }, 

            Package (0x02)
            {
                0x0218, 
                0xA8
            }, 

            Package (0x02)
            {
                0x022A, 
                0xC3
            }, 

            Package (0x02)
            {
                0x023D, 
                0xDD
            }, 

            Package (0x02)
            {
                0x024F, 
                0xF4
            }, 

            Package (0x02)
            {
                0x0261, 
                0x010B
            }, 

            Package (0x02)
            {
                0x0274, 
                0x011F
            }, 

            Package (0x02)
            {
                0x032C, 
                0x01BD
            }, 

            Package (0x02)
            {
                0x03D7, 
                0x0227
            }, 

            Package (0x02)
            {
                0x048B, 
                0x026D
            }, 

            Package (0x02)
            {
                0x053E, 
                0x02A1
            }, 

            Package (0x02)
            {
                0x05F7, 
                0x02C6
            }, 

            Package (0x02)
            {
                0x06A8, 
                0x02E6
            }, 

            Package (0x02)
            {
                0x075D, 
                0x02FF
            }, 

            Package (0x02)
            {
                0x0818, 
                0x0311
            }, 

            Package (0x02)
            {
                0x08CF, 
                0x0322
            }, 

            Package (0x02)
            {
                0x179C, 
                0x0381
            }, 

            Package (0x02)
            {
                0x2DDC, 
                0x039C
            }, 

            Package (0x02)
            {
                0x44A8, 
                0x039E
            }, 

            Package (0x02)
            {
                0x5C35, 
                0x0397
            }, 

            Package (0x02)
            {
                0x747D, 
                0x038D
            }, 

            Package (0x02)
            {
                0x8D7F, 
                0x0382
            }, 

            Package (0x02)
            {
                0xA768, 
                0x0376
            }, 

            Package (0x02)
            {
                0xC23B, 
                0x0369
            }, 

            Package (0x02)
            {
                0xDE26, 
                0x035A
            }, 

            Package (0x02)
            {
                0xFB7C, 
                0x034A
            }
        })
        Name (CEUP, Package (0x06)
        {
            0x80000000, 
            0x80000000, 
            0x80000000, 
            0x80000000, 
            0x80000000, 
            0x80000000
        })
        Method (_TMP, 0, Serialized)  // _TMP: Temperature
        {
            Return (\_SB.IETM.CTOK (PCTP))
        }

        Method (_DTI, 1, NotSerialized)  // _DTI: Device Temperature Indication
        {
            LSTM = Arg0
            Notify (\_SB.PC00.TCPU, 0x91) // Device-Specific
        }

        Method (_NTT, 0, NotSerialized)  // _NTT: Notification Temperature Threshold
        {
            Return (0x0ADE)
        }

        Name (PTYP, Zero)
        Method (_PSS, 0, NotSerialized)  // _PSS: Performance Supported States
        {
            If (CondRefOf (\_SB.PR00._PSS))
            {
                Return (\_SB.PR00._PSS ())
            }
            Else
            {
                Return (Package (0x02)
                {
                    Package (0x06)
                    {
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero
                    }, 

                    Package (0x06)
                    {
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero
                    }
                })
            }
        }

        Method (_TSS, 0, NotSerialized)  // _TSS: Throttling Supported States
        {
            If (CondRefOf (\_SB.PR00._TSS))
            {
                Return (\_SB.PR00._TSS ())
            }
            Else
            {
                Return (Package (0x01)
                {
                    Package (0x05)
                    {
                        One, 
                        Zero, 
                        Zero, 
                        Zero, 
                        Zero
                    }
                })
            }
        }

        Method (_TPC, 0, NotSerialized)  // _TPC: Throttling Present Capabilities
        {
            If (CondRefOf (\_SB.PR00._TPC))
            {
                Return (\_SB.PR00._TPC) /* External reference */
            }
            Else
            {
                Return (Zero)
            }
        }

        Method (_PTC, 0, NotSerialized)  // _PTC: Processor Throttling Control
        {
            If ((CondRefOf (\PF00) && (\PF00 != 0x80000000)))
            {
                If ((\PF00 & 0x04))
                {
                    Return (Package (0x02)
                    {
                        Buffer (0x11)
                        {
                            /* 0000 */  0x82, 0x0C, 0x00, 0x7F, 0x00, 0x00, 0x00, 0x00,  // ........
                            /* 0008 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                            /* 0010 */  0x00                                             // .
                        }, 

                        Buffer (0x11)
                        {
                            /* 0000 */  0x82, 0x0C, 0x00, 0x7F, 0x00, 0x00, 0x00, 0x00,  // ........
                            /* 0008 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                            /* 0010 */  0x00                                             // .
                        }
                    })
                }
                Else
                {
                    Return (Package (0x02)
                    {
                        Buffer (0x11)
                        {
                            /* 0000 */  0x82, 0x0C, 0x00, 0x01, 0x05, 0x00, 0x00, 0x10,  // ........
                            /* 0008 */  0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                            /* 0010 */  0x00                                             // .
                        }, 

                        Buffer (0x11)
                        {
                            /* 0000 */  0x82, 0x0C, 0x00, 0x01, 0x05, 0x00, 0x00, 0x10,  // ........
                            /* 0008 */  0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                            /* 0010 */  0x00                                             // .
                        }
                    })
                }
            }
            Else
            {
                Return (Package (0x02)
                {
                    Buffer (0x11)
                    {
                        /* 0000 */  0x82, 0x0C, 0x00, 0x7F, 0x00, 0x00, 0x00, 0x00,  // ........
                        /* 0008 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                        /* 0010 */  0x00                                             // .
                    }, 

                    Buffer (0x11)
                    {
                        /* 0000 */  0x82, 0x0C, 0x00, 0x7F, 0x00, 0x00, 0x00, 0x00,  // ........
                        /* 0008 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x79,  // .......y
                        /* 0010 */  0x00                                             // .
                    }
                })
            }
        }

        Method (_TSD, 0, NotSerialized)  // _TSD: Throttling State Dependencies
        {
            If (CondRefOf (\_SB.PR00._TSD))
            {
                Return (\_SB.PR00._TSD ())
            }
            Else
            {
                Return (Package (0x01)
                {
                    Package (0x05)
                    {
                        0x05, 
                        Zero, 
                        Zero, 
                        0xFC, 
                        Zero
                    }
                })
            }
        }

        Method (_TDL, 0, NotSerialized)  // _TDL: T-State Depth Limit
        {
            If ((CondRefOf (\_SB.PR00._TSS) && CondRefOf (\_SB.CFGD)))
            {
                If ((\_SB.CFGD & 0x2000))
                {
                    Return ((SizeOf (\_SB.PR00.TSMF) - One))
                }
                Else
                {
                    Return ((SizeOf (\_SB.PR00.TSMC) - One))
                }
            }
            Else
            {
                Return (Zero)
            }
        }

        Method (_PDL, 0, NotSerialized)  // _PDL: P-state Depth Limit
        {
            If (CondRefOf (\_SB.PR00._PSS))
            {
                If ((\_SB.OSCP & 0x0400))
                {
                    Return ((SizeOf (\_SB.PR00.TPSS) - One))
                }
                Else
                {
                    Return ((SizeOf (\_SB.PR00.LPSS) - One))
                }
            }
            Else
            {
                Return (Zero)
            }
        }

        Name (TJMX, 0x6E)
        Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
        {
            Return (Zero)
        }

        Method (_AC0, 0, Serialized)  // _ACx: Active Cooling, x=0-9
        {
            Return (0xFFFFFFFF)
        }

        Method (_AC1, 0, Serialized)  // _ACx: Active Cooling, x=0-9
        {
            Return (0xFFFFFFFF)
        }

        Method (_AC2, 0, Serialized)  // _ACx: Active Cooling, x=0-9
        {
            Return (0xFFFFFFFF)
        }

        Method (_AC3, 0, Serialized)  // _ACx: Active Cooling, x=0-9
        {
            Return (0xFFFFFFFF)
        }

        Method (_AC4, 0, Serialized)  // _ACx: Active Cooling, x=0-9
        {
            Return (0xFFFFFFFF)
        }

        Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
        {
            Return (0xFFFFFFFF)
        }

        Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
        {
            Return (0xFFFFFFFF)
        }

        Method (_CR3, 0, Serialized)  // _CR3: Warm/Standby Temperature
        {
            Return (0xFFFFFFFF)
        }

        Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
        {
            Return (0xFFFFFFFF)
        }

        Method (UVTH, 1, Serialized)
        {
        }
    }

    Scope (\_SB.IETM)
    {
        Name (CTSP, Package (0x01)
        {
            ToUUID ("e145970a-e4c1-4d73-900e-c9c5a69dd067") /* Unknown UUID */
        })
    }

    Scope (\_SB.PC00.TCPU)
    {
        Method (TDPL, 0, Serialized)
        {
            Name (AAAA, Zero)
            Name (BBBB, Zero)
            Name (CCCC, Zero)
            Local0 = CTNL /* \_SB_.PC00.TCPU.CTNL */
            If (((Local0 == One) || (Local0 == 0x02)))
            {
                Local0 = \_SB.CLVL /* External reference */
            }
            Else
            {
                Return (Package (0x01)
                {
                    Zero
                })
            }

            If ((CLCK == One))
            {
                Local0 = One
            }

            AAAA = CPNU (\_SB.PL10, One)
            BBBB = CPNU (\_SB.PL11, One)
            CCCC = CPNU (\_SB.PL12, One)
            Name (TMP1, Package (0x01)
            {
                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }
            })
            Name (TMP2, Package (0x02)
            {
                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }, 

                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }
            })
            Name (TMP3, Package (0x03)
            {
                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }, 

                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }, 

                Package (0x05)
                {
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000, 
                    0x80000000
                }
            })
            If ((Local0 == 0x03))
            {
                If ((AAAA > BBBB))
                {
                    If ((AAAA > CCCC))
                    {
                        If ((BBBB > CCCC))
                        {
                            Local3 = Zero
                            LEV0 = Zero
                            Local4 = One
                            LEV1 = One
                            Local5 = 0x02
                            LEV2 = 0x02
                        }
                        Else
                        {
                            Local3 = Zero
                            LEV0 = Zero
                            Local5 = One
                            LEV1 = 0x02
                            Local4 = 0x02
                            LEV2 = One
                        }
                    }
                    Else
                    {
                        Local5 = Zero
                        LEV0 = 0x02
                        Local3 = One
                        LEV1 = Zero
                        Local4 = 0x02
                        LEV2 = One
                    }
                }
                ElseIf ((BBBB > CCCC))
                {
                    If ((AAAA > CCCC))
                    {
                        Local4 = Zero
                        LEV0 = One
                        Local3 = One
                        LEV1 = Zero
                        Local5 = 0x02
                        LEV2 = 0x02
                    }
                    Else
                    {
                        Local4 = Zero
                        LEV0 = One
                        Local5 = One
                        LEV1 = 0x02
                        Local3 = 0x02
                        LEV2 = Zero
                    }
                }
                Else
                {
                    Local5 = Zero
                    LEV0 = 0x02
                    Local4 = One
                    LEV1 = One
                    Local3 = 0x02
                    LEV2 = Zero
                }

                Local1 = (\_SB.TAR0 + One)
                Local2 = (Local1 * 0x64)
                DerefOf (TMP3 [Local3]) [Zero] = AAAA /* \_SB_.PC00.TCPU.TDPL.AAAA */
                DerefOf (TMP3 [Local3]) [One] = Local2
                DerefOf (TMP3 [Local3]) [0x02] = \_SB.CTC0 /* External reference */
                DerefOf (TMP3 [Local3]) [0x03] = Local1
                DerefOf (TMP3 [Local3]) [0x04] = Zero
                Local1 = (\_SB.TAR1 + One)
                Local2 = (Local1 * 0x64)
                DerefOf (TMP3 [Local4]) [Zero] = BBBB /* \_SB_.PC00.TCPU.TDPL.BBBB */
                DerefOf (TMP3 [Local4]) [One] = Local2
                DerefOf (TMP3 [Local4]) [0x02] = \_SB.CTC1 /* External reference */
                DerefOf (TMP3 [Local4]) [0x03] = Local1
                DerefOf (TMP3 [Local4]) [0x04] = Zero
                Local1 = (\_SB.TAR2 + One)
                Local2 = (Local1 * 0x64)
                DerefOf (TMP3 [Local5]) [Zero] = CCCC /* \_SB_.PC00.TCPU.TDPL.CCCC */
                DerefOf (TMP3 [Local5]) [One] = Local2
                DerefOf (TMP3 [Local5]) [0x02] = \_SB.CTC2 /* External reference */
                DerefOf (TMP3 [Local5]) [0x03] = Local1
                DerefOf (TMP3 [Local5]) [0x04] = Zero
                Return (TMP3) /* \_SB_.PC00.TCPU.TDPL.TMP3 */
            }

            If ((Local0 == 0x02))
            {
                If ((AAAA > BBBB))
                {
                    Local3 = Zero
                    Local4 = One
                    LEV0 = Zero
                    LEV1 = One
                    LEV2 = Zero
                }
                Else
                {
                    Local4 = Zero
                    Local3 = One
                    LEV0 = One
                    LEV1 = Zero
                    LEV2 = Zero
                }

                Local1 = (\_SB.TAR0 + One)
                Local2 = (Local1 * 0x64)
                DerefOf (TMP2 [Local3]) [Zero] = AAAA /* \_SB_.PC00.TCPU.TDPL.AAAA */
                DerefOf (TMP2 [Local3]) [One] = Local2
                DerefOf (TMP2 [Local3]) [0x02] = \_SB.CTC0 /* External reference */
                DerefOf (TMP2 [Local3]) [0x03] = Local1
                DerefOf (TMP2 [Local3]) [0x04] = Zero
                Local1 = (\_SB.TAR1 + One)
                Local2 = (Local1 * 0x64)
                DerefOf (TMP2 [Local4]) [Zero] = BBBB /* \_SB_.PC00.TCPU.TDPL.BBBB */
                DerefOf (TMP2 [Local4]) [One] = Local2
                DerefOf (TMP2 [Local4]) [0x02] = \_SB.CTC1 /* External reference */
                DerefOf (TMP2 [Local4]) [0x03] = Local1
                DerefOf (TMP2 [Local4]) [0x04] = Zero
                Return (TMP2) /* \_SB_.PC00.TCPU.TDPL.TMP2 */
            }

            If ((Local0 == One))
            {
                Switch (ToInteger (\_SB.CBMI))
                {
                    Case (Zero)
                    {
                        Local1 = (\_SB.TAR0 + One)
                        Local2 = (Local1 * 0x64)
                        DerefOf (TMP1 [Zero]) [Zero] = AAAA /* \_SB_.PC00.TCPU.TDPL.AAAA */
                        DerefOf (TMP1 [Zero]) [One] = Local2
                        DerefOf (TMP1 [Zero]) [0x02] = \_SB.CTC0 /* External reference */
                        DerefOf (TMP1 [Zero]) [0x03] = Local1
                        DerefOf (TMP1 [Zero]) [0x04] = Zero
                        LEV0 = Zero
                        LEV1 = Zero
                        LEV2 = Zero
                    }
                    Case (One)
                    {
                        Local1 = (\_SB.TAR1 + One)
                        Local2 = (Local1 * 0x64)
                        DerefOf (TMP1 [Zero]) [Zero] = BBBB /* \_SB_.PC00.TCPU.TDPL.BBBB */
                        DerefOf (TMP1 [Zero]) [One] = Local2
                        DerefOf (TMP1 [Zero]) [0x02] = \_SB.CTC1 /* External reference */
                        DerefOf (TMP1 [Zero]) [0x03] = Local1
                        DerefOf (TMP1 [Zero]) [0x04] = Zero
                        LEV0 = One
                        LEV1 = One
                        LEV2 = One
                    }
                    Case (0x02)
                    {
                        Local1 = (\_SB.TAR2 + One)
                        Local2 = (Local1 * 0x64)
                        DerefOf (TMP1 [Zero]) [Zero] = CCCC /* \_SB_.PC00.TCPU.TDPL.CCCC */
                        DerefOf (TMP1 [Zero]) [One] = Local2
                        DerefOf (TMP1 [Zero]) [0x02] = \_SB.CTC2 /* External reference */
                        DerefOf (TMP1 [Zero]) [0x03] = Local1
                        DerefOf (TMP1 [Zero]) [0x04] = Zero
                        LEV0 = 0x02
                        LEV1 = 0x02
                        LEV2 = 0x02
                    }

                }

                Return (TMP1) /* \_SB_.PC00.TCPU.TDPL.TMP1 */
            }

            Return (Zero)
        }

        Name (MAXT, Zero)
        Method (TDPC, 0, NotSerialized)
        {
            Return (MAXT) /* \_SB_.PC00.TCPU.MAXT */
        }

        Name (LEV0, Zero)
        Name (LEV1, Zero)
        Name (LEV2, Zero)
        Method (STDP, 1, Serialized)
        {
            If ((Arg0 >= \_SB.CLVL))
            {
                Return (Zero)
            }

            Switch (ToInteger (Arg0))
            {
                Case (Zero)
                {
                    Local0 = LEV0 /* \_SB_.PC00.TCPU.LEV0 */
                }
                Case (One)
                {
                    Local0 = LEV1 /* \_SB_.PC00.TCPU.LEV1 */
                }
                Case (0x02)
                {
                    Local0 = LEV2 /* \_SB_.PC00.TCPU.LEV2 */
                }

            }

            Switch (ToInteger (Local0))
            {
                Case (Zero)
                {
                    CPL0 ()
                }
                Case (One)
                {
                    CPL1 ()
                }
                Case (0x02)
                {
                    CPL2 ()
                }

            }

            Notify (\_SB.PC00.TCPU, 0x83) // Device-Specific Change
        }
    }

    Scope (\_SB)
    {
        Device (TPCH)
        {
            Name (_HID, "INTC1045")  // _HID: Hardware ID
            Name (_UID, "TPCH")  // _UID: Unique ID
            Name (_STR, Unicode ("Intel PCH FIVR Participant"))  // _STR: Description String
            Name (PTYP, 0x05)
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((\PCHE == One))
                {
                    Return (0x0F)
                }
                Else
                {
                    Return (Zero)
                }
            }

            Method (RFC0, 1, Serialized)
            {
                IPCS (0xA3, One, 0x08, Zero, Arg0, Zero, Zero)
                Return (Package (0x01)
                {
                    Zero
                })
            }

            Method (RFC1, 1, Serialized)
            {
                IPCS (0xA3, One, 0x08, One, Arg0, Zero, Zero)
                Return (Package (0x01)
                {
                    Zero
                })
            }

            Method (SEMI, 1, Serialized)
            {
                IPCS (0xA3, One, 0x08, 0x02, Arg0, Zero, Zero)
                Return (Package (0x01)
                {
                    Zero
                })
            }

            Method (PKGC, 1, Serialized)
            {
                Name (PPKG, Package (0x02)
                {
                    Zero, 
                    Zero
                })
                PPKG [Zero] = DerefOf (Arg0 [Zero])
                PPKG [One] = DerefOf (Arg0 [One])
                Return (PPKG) /* \_SB_.TPCH.PKGC.PPKG */
            }

            Method (GFC0, 0, Serialized)
            {
                Local0 = IPCS (0xA3, Zero, 0x08, Zero, Zero, Zero, Zero)
                Local1 = \_SB.TPCH.PKGC (Local0)
                Return (Local1)
            }

            Method (GFC1, 0, Serialized)
            {
                Local0 = IPCS (0xA3, Zero, 0x08, One, Zero, Zero, Zero)
                Local1 = \_SB.TPCH.PKGC (Local0)
                Return (Local1)
            }

            Method (GEMI, 0, Serialized)
            {
                Local0 = IPCS (0xA3, Zero, 0x08, 0x02, Zero, Zero, Zero)
                Local1 = \_SB.TPCH.PKGC (Local0)
                Return (Local1)
            }

            Method (GFFS, 0, Serialized)
            {
                Local0 = IPCS (0xA3, Zero, 0x08, 0x03, Zero, Zero, Zero)
                Local1 = \_SB.TPCH.PKGC (Local0)
                Return (Local1)
            }

            Method (GFCS, 0, Serialized)
            {
                Local0 = IPCS (0xA3, Zero, 0x08, 0x04, Zero, Zero, Zero)
                Local1 = \_SB.TPCH.PKGC (Local0)
                Return (Local1)
            }
        }
    }

    Scope (\_SB.IETM)
    {
        Name (DP2P, Package (0x01)
        {
            ToUUID ("9e04115a-ae87-4d1c-9500-0f3e340bfe75") /* Unknown UUID */
        })
        Name (DPSP, Package (0x01)
        {
            ToUUID ("42a441d6-ae6a-462b-a84b-4a8ce79027d3") /* Unknown UUID */
        })
        Name (DASP, Package (0x01)
        {
            ToUUID ("3a95c389-e4b8-4629-a526-c52c88626bae") /* Unknown UUID */
        })
        Name (DA2P, Package (0x01)
        {
            ToUUID ("0e56fab6-bdfc-4e8c-8246-40ecfd4d74ea") /* Unknown UUID */
        })
        Name (DCSP, Package (0x01)
        {
            ToUUID ("97c68ae7-15fa-499c-b8c9-5da81d606e0a") /* Unknown UUID */
        })
        Name (RFIP, Package (0x01)
        {
            ToUUID ("c4ce1849-243a-49f3-b8d5-f97002f38e6a") /* Unknown UUID */
        })
        Name (POBP, Package (0x01)
        {
            ToUUID ("f5a35014-c209-46a4-993a-eb56de7530a1") /* Unknown UUID */
        })
        Name (DAPP, Package (0x01)
        {
            ToUUID ("63be270f-1c11-48fd-a6f7-3af253ff3e2d") /* Unknown UUID */
        })
        Name (DVSP, Package (0x01)
        {
            ToUUID ("6ed722a7-9240-48a5-b479-31eef723d7cf") /* Unknown UUID */
        })
        Name (DPID, Package (0x01)
        {
            ToUUID ("42496e14-bc1b-46e8-a798-ca915464426f") /* Unknown UUID */
        })
    }

    Scope (\_SB.IETM)
    {
        Method (TEVT, 2, Serialized)
        {
            Switch (Arg0)
            {
                Case ("IETM")
                {
                    Notify (\_SB.IETM, Arg1)
                }
                Case ("TCPU")
                {
                    Notify (\_SB.PC00.TCPU, Arg1)
                }
                Case ("TPCH")
                {
                    Notify (\_SB.TPCH, Arg1)
                }

            }

            If (\ECON)
            {
                Switch (Arg0)
                {
                    Case ("CHRG")
                    {
                    }
                    Case ("SEN2")
                    {
                    }
                    Case ("SEN3")
                    {
                    }
                    Case ("SEN4")
                    {
                    }
                    Case ("SEN5")
                    {
                    }
                    Case ("TFN1")
                    {
                    }
                    Case ("TPWR")
                    {
                    }

                }
            }
        }
    }

    Scope (\_SB.IETM)
    {
        Method (GDDV, 0, Serialized)
        {
            Return (Package (0x01)
            {
                Buffer (0x0337)
                {
                    /* 0000 */  0xE5, 0x1F, 0x94, 0x00, 0x00, 0x00, 0x00, 0x02,  // ........
                    /* 0008 */  0x00, 0x00, 0x00, 0x40, 0x67, 0x64, 0x64, 0x76,  // ...@gddv
                    /* 0010 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0018 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0020 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0028 */  0x00, 0x00, 0x00, 0x00, 0x4F, 0x45, 0x4D, 0x20,  // ....OEM 
                    /* 0030 */  0x45, 0x78, 0x70, 0x6F, 0x72, 0x74, 0x65, 0x64,  // Exported
                    /* 0038 */  0x20, 0x44, 0x61, 0x74, 0x61, 0x56, 0x61, 0x75,  //  DataVau
                    /* 0040 */  0x6C, 0x74, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // lt......
                    /* 0048 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0050 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0058 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0060 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 0068 */  0x00, 0x00, 0x00, 0x00, 0xB2, 0xE8, 0x89, 0x4D,  // .......M
                    /* 0070 */  0x20, 0x90, 0x6E, 0x2F, 0xEB, 0x5F, 0x02, 0xC5,  //  .n/._..
                    /* 0078 */  0x36, 0xB1, 0xCD, 0xA0, 0x03, 0xCF, 0xE7, 0x03,  // 6.......
                    /* 0080 */  0xC1, 0xB8, 0x3E, 0xD2, 0x77, 0x4E, 0xD1, 0x7A,  // ..>.wN.z
                    /* 0088 */  0xC1, 0x01, 0x46, 0xBA, 0xA3, 0x02, 0x00, 0x00,  // ..F.....
                    /* 0090 */  0x52, 0x45, 0x50, 0x4F, 0x5D, 0x00, 0x00, 0x00,  // REPO]...
                    /* 0098 */  0x01, 0xE5, 0x1E, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
                    /* 00A0 */  0x00, 0x00, 0x72, 0x87, 0xCD, 0xFF, 0x6D, 0x24,  // ..r...m$
                    /* 00A8 */  0x47, 0xDB, 0x3D, 0x24, 0x92, 0xB4, 0x16, 0x6F,  // G.=$...o
                    /* 00B0 */  0x45, 0xD8, 0xC3, 0xF5, 0x66, 0x14, 0x9F, 0x22,  // E...f.."
                    /* 00B8 */  0xD7, 0xF7, 0xDE, 0x67, 0x90, 0x9A, 0xA2, 0x0D,  // ...g....
                    /* 00C0 */  0x39, 0x25, 0xAD, 0xC3, 0x1A, 0xAD, 0x52, 0x0B,  // 9%....R.
                    /* 00C8 */  0x75, 0x38, 0xE1, 0xA4, 0x14, 0x43, 0xBB, 0xFC,  // u8...C..
                    /* 00D0 */  0x88, 0x74, 0xE2, 0x36, 0xFA, 0x98, 0xA1, 0x2B,  // .t.6...+
                    /* 00D8 */  0xBC, 0x0B, 0xF9, 0xC0, 0xD5, 0x12, 0xC1, 0x3C,  // .......<
                    /* 00E0 */  0x25, 0xF2, 0xF2, 0x9F, 0x30, 0xE8, 0xBE, 0x4F,  // %...0..O
                    /* 00E8 */  0xA7, 0x54, 0xDC, 0x73, 0x4B, 0x61, 0x67, 0x43,  // .T.sKagC
                    /* 00F0 */  0x47, 0xED, 0xE1, 0x82, 0xB8, 0xA3, 0xC3, 0x51,  // G......Q
                    /* 00F8 */  0xDA, 0xB4, 0x27, 0x85, 0x41, 0x5B, 0x29, 0x33,  // ..'.A[)3
                    /* 0100 */  0x2B, 0xEA, 0x55, 0xBC, 0x36, 0xA2, 0x06, 0x83,  // +.U.6...
                    /* 0108 */  0x8B, 0xEF, 0x63, 0x1D, 0xB8, 0x5E, 0x39, 0x34,  // ..c..^94
                    /* 0110 */  0x4C, 0x80, 0x46, 0x18, 0x4C, 0xEC, 0x9B, 0x92,  // L.F.L...
                    /* 0118 */  0x24, 0x47, 0x7F, 0xD8, 0xE8, 0x0D, 0x84, 0x60,  // $G.....`
                    /* 0120 */  0x6B, 0x5D, 0xC4, 0x38, 0x78, 0x84, 0x69, 0x11,  // k].8x.i.
                    /* 0128 */  0xB6, 0xA6, 0xAF, 0x28, 0x55, 0x59, 0xAF, 0xC0,  // ...(UY..
                    /* 0130 */  0x3F, 0x7E, 0xD8, 0xFD, 0x93, 0x46, 0x60, 0xBD,  // ?~...F`.
                    /* 0138 */  0x94, 0x86, 0x0B, 0xD0, 0x6C, 0x50, 0xAE, 0x18,  // ....lP..
                    /* 0140 */  0x4D, 0xB9, 0xEE, 0xDD, 0x79, 0x1C, 0x76, 0x1E,  // M...y.v.
                    /* 0148 */  0xB3, 0xC8, 0xF1, 0xEF, 0xA4, 0x4D, 0x0E, 0x50,  // .....M.P
                    /* 0150 */  0x58, 0xA0, 0xA8, 0x94, 0xA4, 0xF8, 0x03, 0x64,  // X......d
                    /* 0158 */  0x15, 0x8A, 0x67, 0xDD, 0xA4, 0x01, 0x61, 0xD7,  // ..g...a.
                    /* 0160 */  0x0B, 0xF5, 0xD8, 0x34, 0x82, 0xB2, 0x6B, 0x58,  // ...4..kX
                    /* 0168 */  0x1D, 0xFC, 0x5A, 0xA5, 0x67, 0x52, 0x90, 0x25,  // ..Z.gR.%
                    /* 0170 */  0x4C, 0x20, 0x3B, 0xE1, 0xE3, 0xBE, 0x4D, 0x11,  // L ;...M.
                    /* 0178 */  0xD8, 0xC7, 0xB3, 0x16, 0x81, 0x72, 0x1E, 0x79,  // .....r.y
                    /* 0180 */  0x85, 0x13, 0x6B, 0x7E, 0x5F, 0x60, 0x12, 0x30,  // ..k~_`.0
                    /* 0188 */  0x57, 0x45, 0xD9, 0x7E, 0x40, 0x58, 0xAC, 0x57,  // WE.~@X.W
                    /* 0190 */  0xE9, 0x17, 0x06, 0x87, 0x6C, 0xBA, 0xF0, 0xC8,  // ....l...
                    /* 0198 */  0x13, 0x28, 0x32, 0x61, 0x9E, 0x16, 0xAB, 0x82,  // .(2a....
                    /* 01A0 */  0x2B, 0xEE, 0x06, 0xDD, 0x12, 0x3A, 0x60, 0xB7,  // +....:`.
                    /* 01A8 */  0x57, 0x01, 0x9E, 0x63, 0x5F, 0x62, 0x74, 0x2E,  // W..c_bt.
                    /* 01B0 */  0x32, 0x99, 0xF6, 0x6F, 0x42, 0x86, 0xB2, 0x6A,  // 2..oB..j
                    /* 01B8 */  0xEF, 0x53, 0xD5, 0xA4, 0x53, 0xE1, 0xD7, 0x4E,  // .S..S..N
                    /* 01C0 */  0xFB, 0x8E, 0x0B, 0x4B, 0xF5, 0x3B, 0x4C, 0x8B,  // ...K.;L.
                    /* 01C8 */  0x58, 0x8C, 0x48, 0xF3, 0x6F, 0xD0, 0x11, 0x36,  // X.H.o..6
                    /* 01D0 */  0x5F, 0xD6, 0xAF, 0x82, 0x8A, 0x31, 0x36, 0xD6,  // _....16.
                    /* 01D8 */  0xE8, 0xF4, 0xAF, 0x80, 0x8F, 0x4F, 0x92, 0x3C,  // .....O.<
                    /* 01E0 */  0x3B, 0x0A, 0xA0, 0xB7, 0xC5, 0xD4, 0x02, 0x6D,  // ;......m
                    /* 01E8 */  0xD7, 0x6A, 0x76, 0x19, 0x5E, 0xDD, 0x74, 0x43,  // .jv.^.tC
                    /* 01F0 */  0x3C, 0x37, 0xB0, 0xC1, 0x94, 0x68, 0xDD, 0x69,  // <7...h.i
                    /* 01F8 */  0x89, 0x42, 0xD5, 0xF0, 0x79, 0x95, 0x45, 0x64,  // .B..y.Ed
                    /* 0200 */  0x8C, 0xD8, 0x72, 0x82, 0xE1, 0xFF, 0x5E, 0x81,  // ..r...^.
                    /* 0208 */  0xB4, 0xE3, 0x1B, 0x15, 0xCA, 0x68, 0x02, 0xDD,  // .....h..
                    /* 0210 */  0xD8, 0xA3, 0x0B, 0xDE, 0x80, 0x8B, 0x2F, 0x84,  // ....../.
                    /* 0218 */  0x74, 0xF8, 0x35, 0x70, 0xBB, 0x5E, 0x52, 0x2C,  // t.5p.^R,
                    /* 0220 */  0x83, 0x11, 0x44, 0x74, 0x45, 0x53, 0x6D, 0x83,  // ..DtESm.
                    /* 0228 */  0x1F, 0xBE, 0x00, 0x25, 0xE1, 0xDA, 0xAE, 0x79,  // ...%...y
                    /* 0230 */  0x38, 0x82, 0x86, 0x6C, 0x67, 0xA2, 0x37, 0xFF,  // 8..lg.7.
                    /* 0238 */  0x10, 0x27, 0x85, 0x58, 0xDC, 0xC8, 0x51, 0xCA,  // .'.X..Q.
                    /* 0240 */  0x32, 0x18, 0xB2, 0x70, 0xFC, 0x45, 0x74, 0x7F,  // 2..p.Et.
                    /* 0248 */  0xD3, 0xFD, 0x91, 0x96, 0xE3, 0xBB, 0x49, 0xB0,  // ......I.
                    /* 0250 */  0x7F, 0x30, 0x24, 0xCC, 0x95, 0xBD, 0x24, 0xF7,  // .0$...$.
                    /* 0258 */  0xA3, 0x37, 0x3D, 0x39, 0xF1, 0x27, 0x13, 0x5D,  // .7=9.'.]
                    /* 0260 */  0xD4, 0xDC, 0x02, 0x59, 0xA0, 0x93, 0x37, 0xE8,  // ...Y..7.
                    /* 0268 */  0x7C, 0x80, 0x7F, 0xD6, 0xB8, 0x30, 0xDC, 0x35,  // |....0.5
                    /* 0270 */  0x66, 0xBD, 0x5F, 0x82, 0xC4, 0x5E, 0xCC, 0x2E,  // f._..^..
                    /* 0278 */  0x6B, 0xEF, 0x32, 0x68, 0xEC, 0x24, 0xC8, 0xA3,  // k.2h.$..
                    /* 0280 */  0x7F, 0x5A, 0xD5, 0x22, 0x6C, 0x70, 0x02, 0xD0,  // .Z."lp..
                    /* 0288 */  0xD6, 0xCE, 0x52, 0xAD, 0xA6, 0xF1, 0x49, 0x4A,  // ..R...IJ
                    /* 0290 */  0xAE, 0xFD, 0x4F, 0x76, 0xEF, 0x98, 0x20, 0x86,  // ..Ov.. .
                    /* 0298 */  0x33, 0xFD, 0xFD, 0xF9, 0x30, 0x6C, 0x64, 0xC6,  // 3...0ld.
                    /* 02A0 */  0x80, 0x75, 0x26, 0xD9, 0x01, 0x4F, 0x2B, 0xA6,  // .u&..O+.
                    /* 02A8 */  0x69, 0xD4, 0x20, 0xE2, 0x32, 0x51, 0xC6, 0x22,  // i. .2Q."
                    /* 02B0 */  0xA4, 0xBC, 0x4B, 0x22, 0x64, 0x2B, 0x2F, 0x49,  // ..K"d+/I
                    /* 02B8 */  0x3C, 0x2B, 0x40, 0xAB, 0xD9, 0x5C, 0x0B, 0x28,  // <+@..\.(
                    /* 02C0 */  0xBA, 0x51, 0x6B, 0xF7, 0x45, 0x76, 0x05, 0x8D,  // .Qk.Ev..
                    /* 02C8 */  0x95, 0x5F, 0x9F, 0x69, 0x15, 0xB8, 0x51, 0x2A,  // ._.i..Q*
                    /* 02D0 */  0x4E, 0x6F, 0x96, 0x11, 0x6E, 0xCB, 0xC5, 0x03,  // No..n...
                    /* 02D8 */  0x19, 0x58, 0xE9, 0x87, 0x9E, 0x5A, 0xC1, 0xCB,  // .X...Z..
                    /* 02E0 */  0x72, 0x1D, 0xCD, 0xB5, 0xF2, 0x88, 0x38, 0xCE,  // r.....8.
                    /* 02E8 */  0x53, 0x30, 0x16, 0xE5, 0xD4, 0x39, 0xD5, 0x89,  // S0...9..
                    /* 02F0 */  0xCD, 0x29, 0x39, 0x73, 0x20, 0x55, 0xE1, 0xC0,  // .)9s U..
                    /* 02F8 */  0x4E, 0xB6, 0xFD, 0x7E, 0xBF, 0x30, 0x75, 0xA1,  // N..~.0u.
                    /* 0300 */  0xEC, 0x29, 0xBE, 0xEC, 0x8B, 0x0B, 0x1C, 0x05,  // .)......
                    /* 0308 */  0x78, 0xF1, 0xB8, 0x89, 0xE5, 0xE5, 0x9C, 0x52,  // x......R
                    /* 0310 */  0xE3, 0xCC, 0xDB, 0x28, 0xD5, 0xD1, 0x6C, 0xB5,  // ...(..l.
                    /* 0318 */  0x0A, 0xD6, 0x0D, 0x27, 0xA7, 0xAB, 0x6A, 0xC5,  // ...'..j.
                    /* 0320 */  0x16, 0x25, 0x29, 0x54, 0xF4, 0x05, 0xB9, 0x06,  // .%)T....
                    /* 0328 */  0x67, 0xDE, 0x63, 0x49, 0x6E, 0xB8, 0xAC, 0x13,  // g.cIn...
                    /* 0330 */  0x28, 0x24, 0x47, 0x83, 0xE2, 0x5E, 0x00         // ($G..^.
                }
            })
        }

        Method (IMOK, 1, NotSerialized)
        {
            Return (Arg0)
        }
    }
}

