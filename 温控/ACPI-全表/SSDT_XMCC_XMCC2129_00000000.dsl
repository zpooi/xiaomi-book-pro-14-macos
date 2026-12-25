/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20260408 (32-bit version)
 * Copyright (c) 2000 - 2026 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of SSDT_XMCC_XMCC2129_00000000.aml
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x0000399A (14746)
 *     Revision         0x02
 *     Checksum         0xD7
 *     OEM ID           "XMCC"
 *     OEM Table ID     "XMCC2129"
 *     OEM Revision     0x00000000 (0)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20160422 (538313762)
 */
DefinitionBlock ("", "SSDT", 2, "XMCC", "XMCC2129", 0x00000000)
{
    External (_SB_.GNUM, MethodObj)    // 1 Arguments
    External (_SB_.IETM, DeviceObj)
    External (_SB_.INUM, MethodObj)    // 1 Arguments
    External (_SB_.PC00.GFX0.CLID, UnknownObj)
    External (_SB_.PC00.GFX0.DD1F, DeviceObj)
    External (_SB_.PC00.GFX0.GHDS, MethodObj)    // 1 Arguments
    External (_SB_.PC00.GFX0.GLID, MethodObj)    // 1 Arguments
    External (_SB_.PC00.I2C1, DeviceObj)
    External (_SB_.PC00.LPCB, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.SEN1, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.SEN2, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.SEN3, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.SEN4, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.SEN5, DeviceObj)
    External (_SB_.PC00.NTGP, MethodObj)    // 2 Arguments
    External (_SB_.PC00.PEG0.PEGP.LCD0, DeviceObj)
    External (_SB_.PC00.TCPU, DeviceObj)
    External (_SB_.PC00.WMID, DeviceObj)
    External (_SB_.PC00.WMID.CLBU, MethodObj)    // 2 Arguments
    External (_SB_.PC00.WMID.EVBU, BuffObj)
    External (_SB_.PR00, ProcessorObj)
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
    External (_SB_.SHPO, MethodObj)    // 2 Arguments
    External (_SB_.SRXO, MethodObj)    // 2 Arguments
    External (GPDI, UnknownObj)
    External (IGDS, UnknownObj)
    External (LIDS, UnknownObj)
    External (ODV0, IntObj)
    External (OSYS, UnknownObj)
    External (PNOT, MethodObj)    // 0 Arguments
    External (SSMP, UnknownObj)
    External (TCNT, IntObj)
    External (UCMS, UnknownObj)
    External (XDCE, UnknownObj)

    Scope (\)
    {
        OperationRegion (CNVS, SystemMemory, 0x69B2E018, 0x00000800)
        Field (CNVS, AnyAcc, Lock, Preserve)
        {
            SFUN,   8, 
            SPR0,   8, 
            SPR1,   8, 
            SPR2,   8, 
            WNVA,   32, 
            WNVB,   32, 
            WNVC,   32, 
            WNVD,   32, 
            WFLG,   32, 
            WNVS,   32, 
            WNVI,   32, 
            TSMI,   8, 
            Offset (0x400), 
            SKUN,   8, 
            Offset (0x402), 
            TPMD,   8, 
            Offset (0x404), 
            Offset (0x405), 
            Offset (0x406), 
            TPID,   8, 
            Offset (0x408), 
            TPLD,   8, 
            SNUH,   8, 
            SNUL,   8, 
            Offset (0x40C), 
            Offset (0x40D), 
            Offset (0x40E), 
            QNUM,   8, 
            QDTA,   8, 
            FAMD,   8, 
            FANF,   8, 
            Offset (0x413), 
            Offset (0x414), 
            Offset (0x415), 
            Offset (0x416), 
            Offset (0x417), 
            Offset (0x418), 
            AWD0,   8, 
            AWD1,   8, 
            AWD2,   8, 
            AWD3,   8, 
            AWD4,   8, 
            AWD5,   8, 
            AWD6,   8, 
            AWD7,   8, 
            Offset (0x430), 
            UCBA,   32, 
            Offset (0x600), 
            COSI,   16
        }

        Method (TRPS, 2, NotSerialized)
        {
            Acquire (MSMI, 0xFFFF)
            SPR0 = Arg1
            SFUN = Arg0
            SSMP = TSMI /* \TSMI */
            Local0 = SPR0 /* \SPR0 */
            Release (MSMI)
            Return (Local0)
        }
    }

    Scope (\)
    {
        Mutex (MSMI, 0x00)
        Method (WSMI, 1, NotSerialized)
        {
            SFUN = Arg0
            SSMP = TSMI /* \TSMI */
        }

        Method (RBEC, 1, NotSerialized)
        {
            Return (TRPS (0x10, Arg0))
        }

        Method (WBEC, 2, NotSerialized)
        {
            Acquire (MSMI, 0xFFFF)
            SPR1 = Arg1
            SPR0 = Arg0
            SFUN = 0x11
            SSMP = TSMI /* \TSMI */
            Release (MSMI)
        }

        Method (MBEC, 3, NotSerialized)
        {
            Acquire (MSMI, 0xFFFF)
            SPR2 = Arg2
            SPR1 = Arg1
            SPR0 = Arg0
            SFUN = 0x12
            SSMP = TSMI /* \TSMI */
            Release (MSMI)
        }
    }

    Scope (\)
    {
        Name (EMBA, 0xFE802000)
    }

    Scope (\)
    {
        OperationRegion (PRT1, SystemIO, 0x80, 0x02)
        Field (PRT1, WordAcc, Lock, Preserve)
        {
            P80H,   16
        }
    }

    Scope (\_SB.PC00.LPCB)
    {
        Device (EC0)
        {
            Name (_HID, EisaId ("PNP0C09") /* Embedded Controller Device */)  // _HID: Hardware ID
            Name (_GPE, 0x6E)  // _GPE: General Purpose Events
            Name (\ECOK, Zero)
            Name (WOMB, Zero)
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                Return (0x0F)
            }

            Method (_CRS, 0, Serialized)  // _CRS: Current Resource Settings
            {
                Name (BFFR, Buffer (0x12)
                {
                    /* 0000 */  0x47, 0x01, 0x62, 0x00, 0x62, 0x00, 0x00, 0x01,  // G.b.b...
                    /* 0008 */  0x47, 0x01, 0x66, 0x00, 0x66, 0x00, 0x00, 0x01,  // G.f.f...
                    /* 0010 */  0x79, 0x00                                       // y.
                })
                Return (BFFR) /* \_SB_.PC00.LPCB.EC0_._CRS.BFFR */
            }

            OperationRegion (ECMB, SystemMemory, 0xFE802000, 0x0300)
            OperationRegion (RAM, EmbeddedControl, Zero, 0xFF)
            Field (RAM, ByteAcc, Lock, Preserve)
            {
                CMDB,   8, 
                Offset (0x05), 
                CMD3,   8, 
                CMD2,   8, 
                CMD1,   8, 
                CMD0,   8, 
                Offset (0x76), 
                ECSS,   4, 
                EOSS,   4
            }

            Method (_REG, 2, NotSerialized)  // _REG: Region Availability
            {
                If (((Arg0 == 0x03) && (Arg1 == One)))
                {
                    \ECOK = Arg1
                    COSI = OSYS /* External reference */
                    TRPS (0x82, 0x05)
                    DTPJ (Zero)
                    If ((\LIDE != Zero))
                    {
                        LIDS = MLID /* \_SB_.PC00.LPCB.EC0_.MLID */
                        If ((LIDS == Zero))
                        {
                            \_SB.PC00.GFX0.CLID = Zero
                        }

                        If ((LIDS == One))
                        {
                            \_SB.PC00.GFX0.CLID = 0x03
                        }
                    }

                    PNOT ()
                }
            }

            Method (ECPS, 1, NotSerialized)
            {
            }

            Method (ECWK, 1, NotSerialized)
            {
                Notify (BAT0, 0x81) // Information Change
                If (((Arg0 == 0x03) || (Arg0 == 0x04))){}
            }

            Method (ECPE, 1, NotSerialized)
            {
                SNUH = 0x3E
                SNUL = Arg0
                If ((Arg0 == 0x03))
                {
                    TRPS (0x83, One)
                    ECSS = One
                }

                If ((Arg0 == 0x04))
                {
                    EOSS = One
                    TRPS (0x83, 0x02)
                }

                If ((Arg0 == 0x05))
                {
                    TRPS (0x83, 0x03)
                    ECSS = 0x08
                }

                If ((Arg0 == 0x06))
                {
                    EOSS = 0x08
                    TRPS (0x83, 0x04)
                }
            }
        }
    }

    Scope (\_SB)
    {
        Method (SBPS, 1, NotSerialized)
        {
            SNUH = 0x55
            SNUL = Arg0
            COSI = OSYS /* External reference */
            SPR1 = Arg0
            TRPS (0x82, 0x02)
            \_SB.PC00.LPCB.EC0.ECPS (Arg0)
            If (((Arg0 == 0x03) || (Arg0 == 0x04))){}
            If ((Arg0 == 0x03)){}
            If ((Arg0 == 0x04)){}
        }

        Method (SBWK, 1, NotSerialized)
        {
            SNUH = 0xEE
            SNUL = Arg0
            COSI = OSYS /* External reference */
            SPR1 = Arg0
            TRPS (0x82, 0x03)
            \_SB.PC00.LPCB.EC0.ECWK (Arg0)
            \_SB.PC00.LPCB.EC0.DTPJ (Zero)
            If (((Arg0 == 0x03) || (Arg0 == 0x04)))
            {
                If ((\LIDE != Zero))
                {
                    If (IGDS)
                    {
                        LIDS = \_SB.PC00.LPCB.EC0.MLID
                        If ((LIDS == Zero))
                        {
                            \_SB.PC00.GFX0.CLID = 0x80000000
                        }

                        If ((LIDS == One))
                        {
                            \_SB.PC00.GFX0.CLID = 0x80000003
                        }
                    }

                    Notify (\_SB.LID0, 0x80) // Status Change
                }

                PNOT ()
                Notify (\_SB.SLPB, 0x02) // Device Wake
            }

            If ((Arg0 == 0x03)){}
            If ((Arg0 == 0x04)){}
            If (((Arg0 == 0x04) || (Arg0 == 0x05))){}
        }

        Method (OSIN, 0, NotSerialized)
        {
            COSI = OSYS /* External reference */
            TRPS (0x82, One)
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (ECMB, ByteAcc, Lock, Preserve)
        {
            Offset (0x02), 
                ,   5, 
            MACS,   1
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x70), 
                ,   5, 
            EACS,   1
        }

        Name (ACIN, One)
        Device (ADP1)
        {
            Name (_HID, "ACPI0003" /* Power Source Device */)  // _HID: Hardware ID
            Method (_PSR, 0, NotSerialized)  // _PSR: Power Source
            {
                If (WOMB)
                {
                    If (\ECOK)
                    {
                        Local0 = EACS /* \_SB_.PC00.LPCB.EC0_.EACS */
                    }
                    Else
                    {
                        Local1 = RBEC (0x70)
                        Local0 = (Local1 & 0x20)
                    }
                }
                Else
                {
                    Local0 = MACS /* \_SB_.PC00.LPCB.EC0_.MACS */
                }

                If (Local0)
                {
                    ACIN = One
                }
                Else
                {
                    ACIN = Zero
                }

                Return (ACIN) /* \_SB_.PC00.LPCB.EC0_.ACIN */
            }

            Method (_PCL, 0, NotSerialized)  // _PCL: Power Consumer List
            {
                Return (Package (0x01)
                {
                    _SB, 
                })
            }

            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                Return (0x0F)
            }
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (ECMB, ByteAcc, Lock, Preserve)
        {
            Offset (0x08), 
            MB0S,   8, 
            MB1S,   8, 
            Offset (0x84), 
            MBRS,   8
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x02), 
            EBID,   8, 
            Offset (0x17), 
                ,   5, 
            ES0F,   1, 
                ,   1, 
            ES1F,   1, 
            Offset (0x88), 
            EB0A,   1, 
                ,   2, 
            EB0R,   1, 
            EB0L,   1, 
            EB0F,   1, 
            EB0N,   1, 
            Offset (0x89), 
            EB1A,   1, 
                ,   2, 
            EB1R,   1, 
            EB1L,   1, 
            EB1F,   1, 
            EB1N,   1
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x88), 
            EB0S,   8, 
            EB1S,   8
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0xE0), 
            EBRC,   16, 
            EBFC,   16, 
            EBPE,   16, 
            EBAC,   16, 
            EBVO,   16, 
                ,   15, 
            EBCM,   1, 
            EBCU,   16, 
            EBTV,   16
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0xE0), 
            EBDC,   16, 
            EBDV,   16, 
            EBSN,   16, 
            Offset (0xEC), 
            EBBS,   16, 
            EBCY,   16
        }

        Field (RAM, ByteAcc, NoLock, Preserve)
        {
            Offset (0xE0), 
            EBMN,   128
        }

        Field (RAM, ByteAcc, NoLock, Preserve)
        {
            Offset (0xE0), 
            EBDN,   128
        }

        Field (RAM, ByteAcc, NoLock, Preserve)
        {
            Offset (0xE0), 
            EBCH,   128
        }

        Mutex (BATM, 0x00)
        Method (GBIF, 4, NotSerialized)
        {
            Acquire (BATM, 0xFFFF)
            If (Arg2)
            {
                Arg1 [0x02] = 0xFFFFFFFF
                Arg1 [0x03] = 0xFFFFFFFF
                Arg1 [0x05] = 0xFFFFFFFF
                Arg1 [0x06] = Zero
                Arg1 [0x07] = Zero
            }
            Else
            {
                OperationRegion (ECMR, SystemMemory, Arg3, 0xC0)
                Field (ECMR, ByteAcc, Lock, Preserve)
                {
                    MBRC,   16, 
                    MBFC,   16, 
                    MBPE,   16, 
                    MBAC,   16, 
                    MBVO,   16, 
                        ,   15, 
                    MBCM,   1, 
                    MBCU,   16, 
                    MBTV,   16, 
                    MBDC,   16, 
                    MBDV,   16, 
                    MBSN,   16, 
                    Offset (0x1C), 
                    MBBS,   16, 
                    MBCY,   16, 
                    Offset (0x40), 
                    MBMN,   128, 
                    MBDN,   256, 
                    MBCH,   128, 
                    Offset (0xAC), 
                    MBS0,   160
                }

                If (WOMB)
                {
                    EBID = (Arg0 & 0xF0)
                    Local0 = EBCM /* \_SB_.PC00.LPCB.EC0_.EBCM */
                }
                Else
                {
                    Local0 = MBCM /* \_SB_.PC00.LPCB.EC0_.GBIF.MBCM */
                }

                Arg1 [One] = (Local0 ^ One)
                If (WOMB)
                {
                    EBID = (Arg0 | One)
                    If (Local0)
                    {
                        Local1 = (EBDC * 0x0A)
                    }
                    Else
                    {
                        Local1 = EBDC /* \_SB_.PC00.LPCB.EC0_.EBDC */
                    }
                }
                ElseIf (Local0)
                {
                    Local1 = (MBDC * 0x0A)
                }
                Else
                {
                    Local1 = MBDC /* \_SB_.PC00.LPCB.EC0_.GBIF.MBDC */
                }

                Arg1 [0x02] = Local1
                If (WOMB)
                {
                    EBID = (Arg0 & 0xF0)
                    If (Local0)
                    {
                        Local2 = (EBFC * 0x0A)
                    }
                    Else
                    {
                        Local2 = EBFC /* \_SB_.PC00.LPCB.EC0_.EBFC */
                    }
                }
                ElseIf (Local0)
                {
                    Local2 = (MBFC * 0x0A)
                }
                Else
                {
                    Local2 = MBFC /* \_SB_.PC00.LPCB.EC0_.GBIF.MBFC */
                }

                Arg1 [0x03] = Local2
                If (WOMB)
                {
                    EBID = (Arg0 | One)
                    Arg1 [0x05] = EBDV /* \_SB_.PC00.LPCB.EC0_.EBDV */
                }
                Else
                {
                    Arg1 [0x05] = MBDV /* \_SB_.PC00.LPCB.EC0_.GBIF.MBDV */
                }

                Divide (Local2, 0x64, Local7, Local6)
                Local3 = (Local6 * 0x0A)
                Arg1 [0x06] = Local3
                Local4 = 0x04
                Local4 += One
                Local4 *= Local6
                Divide (Local4, 0x02, Local7, Local4)
                Arg1 [0x07] = Local4
                If (WOMB)
                {
                    Arg1 [0x08] = EBCY /* \_SB_.PC00.LPCB.EC0_.EBCY */
                }
                Else
                {
                    Arg1 [0x08] = MBCY /* \_SB_.PC00.LPCB.EC0_.GBIF.MBCY */
                }

                If (WOMB)
                {
                    Local7 = EBSN /* \_SB_.PC00.LPCB.EC0_.EBSN */
                }
                Else
                {
                    Local7 = MBSN /* \_SB_.PC00.LPCB.EC0_.GBIF.MBSN */
                }

                Name (SERN, Buffer (0x06)
                {
                    "     "
                })
                Local6 = 0x04
                While (Local7)
                {
                    Divide (Local7, 0x0A, Local5, Local7)
                    SERN [Local6] = (Local5 + 0x30)
                    Local6--
                }

                Arg1 [0x11] = SERN /* \_SB_.PC00.LPCB.EC0_.GBIF.SERN */
                If (WOMB){}
                Else
                {
                    Arg1 [0x11] = MBS0 /* \_SB_.PC00.LPCB.EC0_.GBIF.MBS0 */
                }

                If (WOMB)
                {
                    EBID = (Arg0 | 0x03)
                    Arg1 [0x10] = EBDN /* \_SB_.PC00.LPCB.EC0_.EBDN */
                }
                Else
                {
                    Arg1 [0x10] = MBDN /* \_SB_.PC00.LPCB.EC0_.GBIF.MBDN */
                }

                If (WOMB)
                {
                    EBID = (Arg0 | 0x04)
                    Arg1 [0x12] = EBCH /* \_SB_.PC00.LPCB.EC0_.EBCH */
                }
                Else
                {
                    Arg1 [0x12] = MBCH /* \_SB_.PC00.LPCB.EC0_.GBIF.MBCH */
                }

                If (WOMB)
                {
                    EBID = (Arg0 | 0x02)
                    Arg1 [0x13] = EBMN /* \_SB_.PC00.LPCB.EC0_.EBMN */
                }
                Else
                {
                    Arg1 [0x13] = MBMN /* \_SB_.PC00.LPCB.EC0_.GBIF.MBMN */
                }
            }

            Release (BATM)
            Return (Arg1)
        }

        Method (GBST, 5, NotSerialized)
        {
            Acquire (BATM, 0xFFFF)
            OperationRegion (ECMR, SystemMemory, Arg4, 0x10)
            Field (ECMR, ByteAcc, Lock, Preserve)
            {
                MBRC,   16, 
                MBFC,   16, 
                MBPE,   16, 
                MBAC,   16, 
                MBVO,   16, 
                    ,   15, 
                MBCM,   1, 
                MBCU,   16, 
                MBTV,   16
            }

            If ((Arg1 & 0x02))
            {
                Local0 = 0x02
            }
            ElseIf ((Arg1 & 0x04))
            {
                Local0 = One
            }
            Else
            {
                Local0 = Zero
            }

            If ((Arg1 & 0x10))
            {
                Local0 |= 0x04
            }

            If ((Arg1 & One))
            {
                If (WOMB)
                {
                    EBID = (Arg0 & 0xF0)
                    Local1 = EBAC /* \_SB_.PC00.LPCB.EC0_.EBAC */
                }
                Else
                {
                    Local1 = MBAC /* \_SB_.PC00.LPCB.EC0_.GBST.MBAC */
                }

                If (Arg2)
                {
                    If (WOMB)
                    {
                        Local2 = (EBRC * 0x0A)
                    }
                    Else
                    {
                        Local2 = (MBRC * 0x0A)
                    }
                }
                ElseIf (WOMB)
                {
                    Local2 = EBRC /* \_SB_.PC00.LPCB.EC0_.EBRC */
                }
                Else
                {
                    Local2 = MBRC /* \_SB_.PC00.LPCB.EC0_.GBST.MBRC */
                }

                If (WOMB)
                {
                    Local3 = EBVO /* \_SB_.PC00.LPCB.EC0_.EBVO */
                }
                Else
                {
                    Local3 = MBVO /* \_SB_.PC00.LPCB.EC0_.GBST.MBVO */
                }

                If ((Local1 >= 0x8000))
                {
                    If ((Local0 & One))
                    {
                        Local1 = (0x00010000 - Local1)
                    }
                    Else
                    {
                        Local1 = Zero
                    }
                }
                ElseIf (((Local0 & 0x02) == Zero))
                {
                    Local1 = Zero
                }

                If (Arg2)
                {
                    Local1 *= Local3
                    Divide (Local1, 0x03E8, Local7, Local1)
                }
            }
            Else
            {
                Local0 = Zero
                Local1 = 0xFFFFFFFF
                Local2 = 0xFFFFFFFF
                Local3 = 0xFFFFFFFF
            }

            Arg3 [Zero] = Local0
            Arg3 [One] = Local1
            Arg3 [0x02] = Local2
            Arg3 [0x03] = Local3
            Release (BATM)
            Return (Arg3)
        }

        Method (SBTP, 3, NotSerialized)
        {
            Acquire (BATM, 0xFFFF)
            If (Arg1)
            {
                If (Arg2)
                {
                    Divide (Arg1, 0x0A, Local7, Local0)
                }
                Else
                {
                    Local0 = Arg1
                }

                Local1 = (Local0 & 0xFF)
                Local2 = (Local0 >> 0x08)
                Local2 &= 0xFF
            }
            Else
            {
                Local1 = Zero
                Local2 = Zero
            }

            If (\ECOK)
            {
                CMD2 = Arg0
                CMD1 = Local2
                CMD0 = Local1
                CMDB = 0xB3
            }
            Else
            {
                WBEC (0x06, Arg0)
                WBEC (0x07, Local2)
                WBEC (0x08, Local1)
                WBEC (Zero, 0xB3)
            }

            Release (BATM)
        }

        Name (B0ST, Zero)
        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A") /* Control Method Battery */)  // _HID: Hardware ID
            Name (_UID, Zero)  // _UID: Unique ID
            Name (_DDN, "0")  // _DDN: DOS Device Name
            Method (_PCL, 0, NotSerialized)  // _PCL: Power Consumer List
            {
                Return (Package (0x01)
                {
                    _SB, 
                })
            }

            Name (B0IP, Package (0x15)
            {
                One, 
                One, 
                0xFFFFFFFF, 
                0xFFFFFFFF, 
                One, 
                0xFFFFFFFF, 
                Zero, 
                Zero, 
                0x64, 
                0x00017318, 
                Zero, 
                Zero, 
                Zero, 
                Zero, 
                One, 
                One, 
                "", 
                "100", 
                "Lion", 
                Zero, 
                Zero
            })
            Name (B0SP, Package (0x04)
            {
                Zero, 
                0xFFFFFFFF, 
                0xFFFFFFFF, 
                0xFFFFFFFF
            })
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If (WOMB)
                {
                    If (\ECOK)
                    {
                        Local1 = EB0A /* \_SB_.PC00.LPCB.EC0_.EB0A */
                        If (EB0N)
                        {
                            Local1 = Zero
                        }
                    }
                    Else
                    {
                        Local0 = RBEC (0x88)
                        Local1 = (Local0 >> Zero)
                        Local1 &= One
                        If ((Local0 & 0x40))
                        {
                            Local1 = Zero
                        }
                    }
                }
                Else
                {
                    Local0 = MB0S /* \_SB_.PC00.LPCB.EC0_.MB0S */
                    Local1 = (Local0 & One)
                    If ((Local0 & 0x40))
                    {
                        Local1 = Zero
                    }
                }

                B0ST = Local1
                If (Local1)
                {
                    Return (0x1F)
                }
                Else
                {
                    Return (0x0F)
                }
            }

            Method (_BIX, 0, NotSerialized)  // _BIX: Battery Information Extended
            {
                Local6 = B0ST /* \_SB_.PC00.LPCB.EC0_.B0ST */
                Local7 = 0x14
                While ((Local6 && Local7))
                {
                    If (WOMB)
                    {
                        If (\ECOK)
                        {
                            Local1 = EB0S /* \_SB_.PC00.LPCB.EC0_.EB0S */
                        }
                        Else
                        {
                            Local1 = RBEC (0x88)
                        }
                    }
                    Else
                    {
                        Local1 = MB0S /* \_SB_.PC00.LPCB.EC0_.MB0S */
                    }

                    If ((Local1 & 0x08))
                    {
                        Local6 = Zero
                    }
                    Else
                    {
                        Sleep (0x01F4)
                        Local7--
                    }
                }

                Return (GBIF (Zero, B0IP, Local6, (EMBA + 0x80)))
            }

            Method (_BST, 0, NotSerialized)  // _BST: Battery Status
            {
                Local0 = (DerefOf (B0IP [One]) ^ One)
                If (WOMB)
                {
                    If (\ECOK)
                    {
                        Local1 = EB0S /* \_SB_.PC00.LPCB.EC0_.EB0S */
                    }
                    Else
                    {
                        Local1 = RBEC (0x88)
                    }
                }
                Else
                {
                    Local1 = MB0S /* \_SB_.PC00.LPCB.EC0_.MB0S */
                }

                Return (GBST (Zero, Local1, Local0, B0SP, (EMBA + 0x80)))
            }

            Method (_BTP, 1, NotSerialized)  // _BTP: Battery Trip Point
            {
                Local0 = (DerefOf (B0IP [One]) ^ One)
                SBTP (Zero, Arg0, Local0)
            }
        }
    }

    Scope (\)
    {
        Mutex (MSGF, 0x00)
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Method (WDBG, 1, NotSerialized)
        {
            If ((Arg0 == 0x79))
            {
                QDTA = Arg0
            }
            ElseIf ((Arg0 == 0x7D))
            {
                QDTA = Arg0
            }
            ElseIf ((Arg0 == 0x21))
            {
                QDTA = Arg0
            }
            Else
            {
                P80H = Arg0
                QNUM = Arg0
                QDTA = Zero
            }
        }

        Method (_Q19, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x19)
            \_SB.PC00.GFX0.GHDS (0x03)
        }

        Method (_Q1C, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x1C)
            Notify (\_SB.PC00.GFX0.DD1F, 0x86) // Device-Specific
            If (CondRefOf (\_SB.PC00.PEG0.PEGP.LCD0))
            {
                Notify (\_SB.PC00.PEG0.PEGP.LCD0, 0x86) // Device-Specific
            }
        }

        Method (_Q1D, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x1D)
            Notify (\_SB.PC00.GFX0.DD1F, 0x87) // Device-Specific
            If (CondRefOf (\_SB.PC00.PEG0.PEGP.LCD0))
            {
                Notify (\_SB.PC00.PEG0.PEGP.LCD0, 0x87) // Device-Specific
            }
        }

        Method (_Q2C, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x2C)
            XWEV (0x2C)
        }

        Method (_Q36, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x36)
            \_TZ.TZ01.CRTF = One
            Sleep (0x64)
            Notify (\_TZ.TZ01, 0x80) // Thermal Status Change
            Notify (\_TZ.TZ00, 0x80) // Thermal Status Change
        }

        Method (_Q3B, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x3B)
            \_TZ.TZ01.HOTF = One
            Notify (\_TZ.TZ01, 0x80) // Thermal Status Change
        }

        Method (_Q3E, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x3E)
            If ((OSYS >= 0x07DF))
            {
                Notify (\_SB.RBTN, 0x80) // Status Change
            }

            XWEV (0x3E)
        }

        Method (_Q40, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x40)
            Notify (BAT0, 0x81) // Information Change
            PNOT ()
        }

        Method (_Q41, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x41)
            Notify (BAT0, 0x81) // Information Change
            PNOT ()
        }

        Method (_Q48, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x48)
            Notify (BAT0, 0x80) // Status Change
        }

        Method (_Q4C, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x4C)
            If (B0ST)
            {
                Notify (BAT0, 0x80) // Status Change
            }
        }

        Method (_Q50, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x50)
            Notify (ADP1, 0x80) // Status Change
            PNOT ()
            DTPJ (0x50)
        }

        Method (_Q51, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x51)
            Notify (ADP1, 0x80) // Status Change
            PNOT ()
            DTPJ (0x51)
        }

        Method (_Q52, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x52)
            If ((\LIDE != Zero))
            {
                \_SB.PC00.GFX0.GLID (One)
            }

            Notify (\_SB.LID0, 0x80) // Status Change
        }

        Method (_Q53, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x53)
            If ((\LIDE != Zero))
            {
                \_SB.PC00.GFX0.GLID (Zero)
            }

            Notify (\_SB.LID0, 0x80) // Status Change
        }

        Method (_Q7B, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x7B)
            TSTC ()
        }

        Method (_Q7C, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x7C)
            DTPJ (0x7C)
        }
    }

    Scope (\)
    {
        Name (PS2E, One)
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (ECMB, ByteAcc, Lock, Preserve)
        {
            Offset (0x06), 
            MBTP,   8
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x4F), 
            ECTP,   8
        }
    }

    Scope (\_SB)
    {
        Method (TPTP, 0, NotSerialized)
        {
            Local0 = \_SB.PC00.LPCB.EC0.MBTP
            Return (Local0)
        }
    }

    Scope (\_SB.PC00.LPCB)
    {
        Device (KBD0)
        {
            Name (_HID, "TIMI1601")  // _HID: Hardware ID
            Name (_CID, EisaId ("PNP0303") /* IBM Enhanced Keyboard (101/102-key, PS/2 Mouse) */)  // _CID: Compatible ID
            Name (_CRS, Buffer (0x16)  // _CRS: Current Resource Settings
            {
                /* 0000 */  0x47, 0x01, 0x60, 0x00, 0x60, 0x00, 0x01, 0x01,  // G.`.`...
                /* 0008 */  0x47, 0x01, 0x64, 0x00, 0x64, 0x00, 0x01, 0x01,  // G.d.d...
                /* 0010 */  0x23, 0x02, 0x00, 0x01, 0x79, 0x00               // #...y.
            })
            Name (_PRS, Buffer (0x10)  // _PRS: Possible Resource Settings
            {
                /* 0000 */  0x31, 0x00, 0x4B, 0x60, 0x00, 0x01, 0x4B, 0x64,  // 1.K`..Kd
                /* 0008 */  0x00, 0x01, 0x22, 0x02, 0x00, 0x38, 0x79, 0x00   // .."..8y.
            })
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((\PS2E == Zero))
                {
                    Return (Zero)
                }
                Else
                {
                    Return (0x0F)
                }
            }
        }

        Device (PS2M)
        {
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((\PS2E == Zero))
                {
                    Return (Zero)
                }

                If ((OSYS >= 0x07DD))
                {
                    If ((TPMD == One))
                    {
                        If ((\_SB.TPTP () != Zero))
                        {
                            Return (Zero)
                        }
                    }
                }

                If ((\_SB.TPTP () == Zero))
                {
                    Return (Zero)
                }

                Return (0x0F)
            }

            Method (_HID, 0, NotSerialized)  // _HID: Hardware ID
            {
                Local0 = \_SB.TPTP ()
                If ((Local0 == 0x02))
                {
                    Return (0x04058416)
                }

                If ((Local0 == 0x04))
                {
                    Return (0x6378981C)
                }

                Return (0x04058416)
            }

            Method (_CID, 0, NotSerialized)  // _CID: Compatible ID
            {
                Local0 = \_SB.TPTP ()
                If ((Local0 == 0x02))
                {
                    Return (Package (0x02)
                    {
                        0x130FD041, 
                        0x8416
                    })
                }

                If ((Local0 == 0x04))
                {
                    Return (Package (0x01)
                    {
                        0x130FD041
                    })
                }

                Return (Package (0x02)
                {
                    0x130FD041, 
                    0x8416
                })
            }

            Name (_CRS, Buffer (0x06)  // _CRS: Current Resource Settings
            {
                 0x23, 0x00, 0x10, 0x01, 0x79, 0x00               // #...y.
            })
            Name (_PRS, Buffer (0x08)  // _PRS: Possible Resource Settings
            {
                 0x31, 0x00, 0x22, 0x00, 0x10, 0x38, 0x79, 0x00   // 1."..8y.
            })
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (ECMB, ByteAcc, Lock, Preserve)
        {
            Offset (0x20), 
            MS0T,   8, 
            MS1T,   8, 
            MS2T,   8, 
            MS3T,   8, 
            MS4T,   8, 
            MS5T,   8, 
            Offset (0x53), 
            MCSS,   1, 
            MCTT,   1, 
            MDTT,   1, 
            MOSD,   1, 
            MVTP,   1, 
            Offset (0x54), 
            MSP0,   8, 
            MSC0,   8, 
            MCC0,   8, 
            MSC1,   8
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x6A), 
            DCCC,   8, 
            Offset (0x7D), 
            TSSR,   8, 
            Offset (0x90), 
            SCPM,   1, 
            Offset (0x92), 
            ESSF,   1, 
            ECTT,   1, 
            EDTT,   1, 
            EOSD,   1, 
            EVTP,   1, 
            ECP1,   1, 
                ,   1, 
            ECP2,   1, 
            Offset (0xA8), 
            ES0T,   8, 
            ES1T,   8, 
            ES2T,   8, 
            ES3T,   8, 
            ES4T,   8, 
            ES5T,   8
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x01), 
            ETID,   8, 
            Offset (0xD0), 
            ESP0,   8, 
            ESC0,   8, 
            ESP1,   8, 
            ESC1,   8
        }

        Method (TMP1, 0, Serialized)
        {
            If (WOMB)
            {
                If (\ECOK)
                {
                    Local0 = ES1T /* \_SB_.PC00.LPCB.EC0_.ES1T */
                }
                Else
                {
                    Local0 = RBEC (0xA9)
                }
            }
            Else
            {
                Local0 = MS1T /* \_SB_.PC00.LPCB.EC0_.MS1T */
            }

            Return (((Local0 * 0x0A) + 0x0AAC))
        }

        Method (TMP2, 0, Serialized)
        {
            If (WOMB)
            {
                If (\ECOK)
                {
                    Local0 = ES2T /* \_SB_.PC00.LPCB.EC0_.ES2T */
                }
                Else
                {
                    Local0 = RBEC (0xAA)
                }
            }
            Else
            {
                Local0 = MS2T /* \_SB_.PC00.LPCB.EC0_.MS2T */
            }

            Return (((Local0 * 0x0A) + 0x0AAC))
        }

        Method (TMP3, 0, Serialized)
        {
            If (WOMB)
            {
                If (\ECOK)
                {
                    Local0 = ES3T /* \_SB_.PC00.LPCB.EC0_.ES3T */
                }
                Else
                {
                    Local0 = RBEC (0xAB)
                }
            }
            Else
            {
                Local0 = MS3T /* \_SB_.PC00.LPCB.EC0_.MS3T */
            }

            Return (((Local0 * 0x0A) + 0x0AAC))
        }

        Method (TMP4, 0, Serialized)
        {
            If (WOMB)
            {
                If (\ECOK)
                {
                    Local0 = ES4T /* \_SB_.PC00.LPCB.EC0_.ES4T */
                }
                Else
                {
                    Local0 = RBEC (0xAC)
                }
            }
            Else
            {
                Local0 = MS4T /* \_SB_.PC00.LPCB.EC0_.MS4T */
            }

            Return (((Local0 * 0x0A) + 0x0AAC))
        }

        Method (TMP5, 0, Serialized)
        {
            If (WOMB)
            {
                If (\ECOK)
                {
                    Local0 = ES5T /* \_SB_.PC00.LPCB.EC0_.ES5T */
                }
                Else
                {
                    Local0 = RBEC (0xAD)
                }
            }
            Else
            {
                Local0 = MS5T /* \_SB_.PC00.LPCB.EC0_.MS5T */
            }

            Return (((Local0 * 0x0A) + 0x0AAC))
        }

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

        Mutex (ATEM, 0x00)
        Method (ATEC, 4, Serialized)
        {
            Acquire (ATEM, 0xFFFF)
            Local0 = Arg0
            Local1 = (Arg1 / 0x0A)
            Local2 = KTOC (Arg2)
            Local3 = Arg3
            If (\ECOK)
            {
                CMD3 = Local0
                CMD2 = Local1
                CMD1 = Local2
                CMD0 = Local3
                CMDB = 0xD9
            }
            Else
            {
                WBEC (0x05, Local0)
                WBEC (0x06, Local1)
                WBEC (0x07, Local2)
                WBEC (0x08, Local3)
                WBEC (Zero, 0xD9)
            }

            Release (ATEM)
        }

        Method (AT01, 2, Serialized)
        {
            ATEC (One, Arg0, Arg1, Zero)
        }

        Method (AT11, 2, Serialized)
        {
            ATEC (One, Arg0, Arg1, One)
        }

        Method (AT02, 2, Serialized)
        {
            ATEC (0x02, Arg0, Arg1, Zero)
        }

        Method (AT12, 2, Serialized)
        {
            ATEC (0x02, Arg0, Arg1, One)
        }

        Method (AT03, 2, Serialized)
        {
            ATEC (0x03, Arg0, Arg1, Zero)
        }

        Method (AT13, 2, Serialized)
        {
            ATEC (0x03, Arg0, Arg1, One)
        }

        Method (AT04, 2, Serialized)
        {
            ATEC (0x04, Arg0, Arg1, Zero)
        }

        Method (AT14, 2, Serialized)
        {
            ATEC (0x04, Arg0, Arg1, One)
        }

        Method (AT05, 2, Serialized)
        {
            ATEC (0x05, Arg0, Arg1, Zero)
        }

        Method (AT15, 2, Serialized)
        {
            ATEC (0x05, Arg0, Arg1, One)
        }

        Method (TSTC, 0, NotSerialized)
        {
            If (\ECOK)
            {
                Local0 = TSSR /* \_SB_.PC00.LPCB.EC0_.TSSR */
            }
            Else
            {
                Local0 = RBEC (0x7D)
            }

            QDTA = Local0
            While (Local0)
            {
                If (\ECOK)
                {
                    TSSR = Zero
                }
                Else
                {
                    WBEC (0x7D, Zero)
                }

                If ((Local0 & 0x20))
                {
                    If (CondRefOf (\_SB.PC00.LPCB.EC0.SEN5))
                    {
                        Notify (\_SB.PC00.LPCB.EC0.SEN5, 0x90) // Device-Specific
                    }
                }

                If ((Local0 & 0x10))
                {
                    If (CondRefOf (\_SB.PC00.LPCB.EC0.SEN4))
                    {
                        Notify (\_SB.PC00.LPCB.EC0.SEN4, 0x90) // Device-Specific
                    }
                }

                If ((Local0 & 0x08))
                {
                    If (CondRefOf (\_SB.PC00.LPCB.EC0.SEN3))
                    {
                        Notify (\_SB.PC00.LPCB.EC0.SEN3, 0x90) // Device-Specific
                    }
                }

                If ((Local0 & 0x04))
                {
                    If (CondRefOf (\_SB.PC00.LPCB.EC0.SEN2))
                    {
                        Notify (\_SB.PC00.LPCB.EC0.SEN2, 0x90) // Device-Specific
                    }
                }

                If ((Local0 & 0x02))
                {
                    If (CondRefOf (\_SB.PC00.LPCB.EC0.SEN1))
                    {
                        Notify (\_SB.PC00.LPCB.EC0.SEN1, 0x90) // Device-Specific
                    }
                }

                If (\ECOK)
                {
                    Local0 = TSSR /* \_SB_.PC00.LPCB.EC0_.TSSR */
                }
                Else
                {
                    Local0 = RBEC (0x7D)
                }

                QDTA = Local0
            }
        }
    }

    Scope (\_TZ)
    {
        Name (TBSE, 0x0AAC)
        Name (CRT0, Zero)
        Name (HOT0, Zero)
        Name (PSV0, Zero)
        ThermalZone (TZ01)
        {
            Name (CRTF, Zero)
            Name (HOTF, Zero)
            Method (_TMP, 0, Serialized)  // _TMP: Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        Local0 = \_SB.PC00.LPCB.EC0.ES0T
                        Local1 = \_SB.PC00.LPCB.EC0.ESSF
                    }
                    Else
                    {
                        Local0 = RBEC (0x92)
                        Local1 = (Local0 & One)
                        Local0 = RBEC (0xA8)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MS0T
                    Local1 = \_SB.PC00.LPCB.EC0.MCSS
                }

                If (HOTF)
                {
                    If ((Local0 <= HOT0))
                    {
                        Local0 = (HOT0 + One)
                    }

                    HOTF = Zero
                }

                If (CRTF)
                {
                    If ((Local0 <= CRT0))
                    {
                        Local0 = (CRT0 + 0x02)
                    }

                    CRTF = Zero
                }

                Return (C2K (Local0))
            }

            Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        \_SB.PC00.LPCB.EC0.ETID = 0x20
                        Local0 = \_SB.PC00.LPCB.EC0.ESC0
                    }
                    Else
                    {
                        WBEC (One, 0x20)
                        Local0 = RBEC (0xD1)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MSC0
                }

                Local0 += 0x02
                If (((Local0 >= 0x80) || (Local0 < 0x1E)))
                {
                    Local0 = 0x78
                }

                CRT0 = Local0
                Return (C2K (Local0))
            }

            Method (_HOT, 0, Serialized)  // _HOT: Hot Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        \_SB.PC00.LPCB.EC0.ETID = 0x20
                        Local0 = \_SB.PC00.LPCB.EC0.ESC0
                    }
                    Else
                    {
                        WBEC (One, 0x20)
                        Local0 = RBEC (0xD1)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MSC0
                }

                If (((Local0 >= 0x80) || (Local0 < 0x1E)))
                {
                    Local0 = 0x75
                }

                HOT0 = Local0
                Return (C2K (Local0))
            }

            Method (_SCP, 1, Serialized)  // _SCP: Set Cooling Policy
            {
                If (\ECOK)
                {
                    \_SB.PC00.LPCB.EC0.SCPM = Arg0
                }
                Else
                {
                    MBEC (0x90, 0xFE, Arg0)
                }
            }

            Method (_PSL, 0, Serialized)  // _PSL: Passive List
            {
                If ((\TCNT == 0x10))
                {
                    Return (Package (0x10)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, , 
                        \_SB.PR07, , 
                        \_SB.PR08, , 
                        \_SB.PR09, , 
                        \_SB.PR10, , 
                        \_SB.PR11, , 
                        \_SB.PR12, , 
                        \_SB.PR13, , 
                        \_SB.PR14, , 
                        \_SB.PR15, 
                    })
                }

                If ((\TCNT == 0x0E))
                {
                    Return (Package (0x0E)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, , 
                        \_SB.PR07, , 
                        \_SB.PR08, , 
                        \_SB.PR09, , 
                        \_SB.PR10, , 
                        \_SB.PR11, , 
                        \_SB.PR12, , 
                        \_SB.PR13, 
                    })
                }

                If ((\TCNT == 0x0C))
                {
                    Return (Package (0x0C)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, , 
                        \_SB.PR07, , 
                        \_SB.PR08, , 
                        \_SB.PR09, , 
                        \_SB.PR10, , 
                        \_SB.PR11, 
                    })
                }

                If ((\TCNT == 0x0A))
                {
                    Return (Package (0x0A)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, , 
                        \_SB.PR07, , 
                        \_SB.PR08, , 
                        \_SB.PR09, 
                    })
                }

                If ((\TCNT == 0x08))
                {
                    Return (Package (0x08)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, , 
                        \_SB.PR07, 
                    })
                }

                If ((\TCNT == 0x07))
                {
                    Return (Package (0x07)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, , 
                        \_SB.PR06, 
                    })
                }

                If ((\TCNT == 0x06))
                {
                    Return (Package (0x06)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, , 
                        \_SB.PR05, 
                    })
                }

                If ((\TCNT == 0x05))
                {
                    Return (Package (0x05)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, , 
                        \_SB.PR04, 
                    })
                }

                If ((\TCNT == 0x04))
                {
                    Return (Package (0x04)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, , 
                        \_SB.PR03, 
                    })
                }

                If ((\TCNT == 0x03))
                {
                    Return (Package (0x03)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, , 
                        \_SB.PR02, 
                    })
                }

                If ((\TCNT == 0x02))
                {
                    Return (Package (0x02)
                    {
                        \_SB.PR00, , 
                        \_SB.PR01, 
                    })
                }

                Return (Package (0x01)
                {
                    \_SB.PR00, 
                })
            }

            Method (_PSV, 0, Serialized)  // _PSV: Passive Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        \_SB.PC00.LPCB.EC0.ETID = 0x20
                        Local0 = \_SB.PC00.LPCB.EC0.ESP0
                    }
                    Else
                    {
                        WBEC (One, 0x20)
                        Local0 = RBEC (0xD0)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MSP0
                }

                If (((Local0 >= 0x80) || (Local0 < 0x1E)))
                {
                    Local0 = 0x5A
                }

                PSV0 = Local0
                Return (C2K (Local0))
            }

            Method (_TC1, 0, Serialized)  // _TC1: Thermal Constant 1
            {
                Return (Zero)
            }

            Method (_TC2, 0, Serialized)  // _TC2: Thermal Constant 2
            {
                Return (0x32)
            }

            Method (_TSP, 0, Serialized)  // _TSP: Thermal Sampling Period
            {
                Return (Zero)
            }
        }

        ThermalZone (TZ00)
        {
            Method (_TMP, 0, Serialized)  // _TMP: Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        Local0 = \_SB.PC00.LPCB.EC0.ES1T
                    }
                    Else
                    {
                        Local0 = RBEC (0xA9)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MS1T
                }

                Return (C2K (Local0))
            }

            Method (_CRT, 0, Serialized)  // _CRT: Critical Temperature
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        \_SB.PC00.LPCB.EC0.ETID = 0x20
                        Local0 = \_SB.PC00.LPCB.EC0.ESC1
                    }
                    Else
                    {
                        WBEC (One, 0x20)
                        Local0 = RBEC (0xD3)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MSC1
                }

                If (((Local0 >= 0x80) || (Local0 < 0x1E)))
                {
                    Local0 = 0x78
                }

                Return (C2K (Local0))
            }
        }

        Method (C2K, 1, NotSerialized)
        {
            Local0 = Arg0
            If ((Local0 <= 0x10))
            {
                Local0 = 0x1E
            }

            If ((Local0 >= 0x7F))
            {
                Local0 = 0x1E
            }

            Local0 = ((Local0 * 0x0A) + TBSE) /* \_TZ_.TBSE */
            Return (Local0)
        }
    }

    Scope (\)
    {
        Name (LIDE, One)
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (ECMB, ByteAcc, Lock, Preserve)
        {
            Offset (0x02), 
                ,   1, 
            MLID,   1
        }

        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x70), 
                ,   1, 
            ELID,   1, 
            Offset (0x72), 
                ,   4, 
            EIDW,   1
        }
    }

    Scope (\_SB)
    {
        Device (LID0)
        {
            Name (_HID, EisaId ("PNP0C0D") /* Lid Device */)  // _HID: Hardware ID
            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((\LIDE == Zero))
                {
                    Return (Zero)
                }
                Else
                {
                    Return (0x0F)
                }
            }

            Method (_LID, 0, NotSerialized)  // _LID: Lid Status
            {
                If (\_SB.PC00.LPCB.EC0.WOMB)
                {
                    If (\ECOK)
                    {
                        Local0 = \_SB.PC00.LPCB.EC0.ELID
                    }
                    Else
                    {
                        Local0 = (RBEC (0x70) & 0x02)
                    }
                }
                Else
                {
                    Local0 = \_SB.PC00.LPCB.EC0.MLID
                }

                If (Local0)
                {
                    Return (One)
                }
                Else
                {
                    Return (Zero)
                }
            }
        }
    }

    Scope (\_SB)
    {
        Device (SLPB)
        {
            Name (_HID, EisaId ("PNP0C0E") /* Sleep Button Device */)  // _HID: Hardware ID
            Name (_STA, 0x0B)  // _STA: Status
        }
    }

    Scope (\)
    {
        Name (B2ED, Buffer (0x1C)
        {
            /* 0000 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
            /* 0008 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
            /* 0010 */  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // ........
            /* 0018 */  0x00, 0x00, 0x00, 0x00                           // ....
        })
        Method (WH15, 2, NotSerialized)
        {
            Acquire (MSMI, 0xFFFF)
            CreateDWordField (Arg1, Zero, DEAX)
            CreateDWordField (Arg1, 0x04, DEBX)
            CreateDWordField (Arg1, 0x08, DECX)
            CreateDWordField (Arg1, 0x0C, DEDX)
            CreateDWordField (B2ED, Zero, OEAX)
            CreateDWordField (B2ED, 0x04, OEBX)
            CreateDWordField (B2ED, 0x08, OECX)
            CreateDWordField (B2ED, 0x0C, OEDX)
            CreateDWordField (B2ED, 0x10, OFLG)
            OECX = DECX /* \WH15.DECX */
            OEDX = DEDX /* \WH15.DEDX */
            If ((\_SB.AMW0.WMID == One))
            {
                CreateDWordField (Arg1, 0x10, DESI)
                CreateDWordField (Arg1, 0x14, DEDI)
                CreateDWordField (B2ED, 0x14, OESI)
                CreateDWordField (B2ED, 0x18, OEDI)
                OESI = DESI /* \WH15.DESI */
                OEDI = DEDI /* \WH15.DEDI */
            }

            WNVA = DEAX /* \WH15.DEAX */
            WNVB = DEBX /* \WH15.DEBX */
            WNVC = DECX /* \WH15.DECX */
            WNVD = DEDX /* \WH15.DEDX */
            If ((\_SB.AMW0.WMID == One))
            {
                WNVS = DESI /* \WH15.DESI */
                WNVI = DEDI /* \WH15.DEDI */
            }

            WSMI (One)
            OEAX = WNVA /* \WNVA */
            OEBX = WNVB /* \WNVB */
            OECX = WNVC /* \WNVC */
            OEDX = WNVD /* \WNVD */
            OFLG = WFLG /* \WFLG */
            If ((\_SB.AMW0.WMID == One))
            {
                OESI = WNVS /* \WNVS */
                OEDI = WNVI /* \WNVI */
            }

            Release (MSMI)
            Return (B2ED) /* \B2ED */
        }
    }

    Scope (\_SB)
    {
        Device (AMW0)
        {
            Name (_HID, EisaId ("PNP0C14") /* Windows Management Instrumentation Device */)  // _HID: Hardware ID
            Name (_UID, "WST")  // _UID: Unique ID
            Name (WLMP, Zero)
            Name (WMID, Zero)
            Name (B0ED, Buffer (0x04)
            {
                 0x00, 0x00, 0x00, 0x00                           // ....
            })
            CreateDWordField (B0ED, Zero, WLID)
            Name (B1ED, Buffer (0x04)
            {
                 0x00, 0x00, 0x00, 0x00                           // ....
            })
            Name (_WDG, Buffer (0x64)
            {
                /* 0000 */  0x81, 0x17, 0xF4, 0xD9, 0x33, 0xF6, 0x00, 0x44,  // ....3..D
                /* 0008 */  0x93, 0x55, 0x60, 0x17, 0x70, 0xBE, 0xC5, 0x10,  // .U`.p...
                /* 0010 */  0x41, 0x41, 0x01, 0x00, 0x1D, 0x37, 0xC3, 0x67,  // AA...7.g
                /* 0018 */  0xA3, 0x95, 0x37, 0x4C, 0xBB, 0x61, 0xDD, 0x47,  // ..7L.a.G
                /* 0020 */  0xB4, 0x91, 0xDA, 0xAB, 0x41, 0x42, 0x01, 0x02,  // ....AB..
                /* 0028 */  0xED, 0x16, 0x1F, 0x43, 0x2B, 0x0C, 0x4C, 0x44,  // ...C+.LD
                /* 0030 */  0xB2, 0x67, 0x27, 0xDE, 0xB1, 0x40, 0xCF, 0x9C,  // .g'..@..
                /* 0038 */  0x41, 0x43, 0x01, 0x02, 0x71, 0xBF, 0xD1, 0x40,  // AC..q..@
                /* 0040 */  0x2D, 0xA8, 0x59, 0x4E, 0xA1, 0x68, 0x39, 0x85,  // -.YN.h9.
                /* 0048 */  0xE0, 0x3B, 0x2E, 0x87, 0xB0, 0x00, 0x01, 0x08,  // .;......
                /* 0050 */  0x21, 0x12, 0x90, 0x05, 0x66, 0xD5, 0xD1, 0x11,  // !...f...
                /* 0058 */  0xB2, 0xF0, 0x00, 0xA0, 0xC9, 0x06, 0x29, 0x10,  // ......).
                /* 0060 */  0x44, 0x44, 0x01, 0x00                           // DD..
            })
            Method (_WED, 1, NotSerialized)  // _Wxx: Wake Event, xx=0x00-0xFF
            {
                P80H = Arg0
                If ((Arg0 == 0xB0))
                {
                    Return (B0ED) /* \_SB_.AMW0.B0ED */
                }
            }

            Method (WQAA, 1, NotSerialized)
            {
                P80H = 0xAA
                Return (B1ED) /* \_SB_.AMW0.B1ED */
            }

            Method (WSAA, 2, NotSerialized)
            {
                P80H = 0xA1
                CreateDWordField (Arg1, Zero, DDD0)
                If ((DDD0 == One))
                {
                    DDD0 += 0x02
                    B1ED [Zero] = DDD0 /* \_SB_.AMW0.WSAA.DDD0 */
                }
            }

            Method (WMAB, 3, NotSerialized)
            {
                P80H = 0xAB
                WLMP = One
                WMID = Zero
                Return (WH15 (Arg1, Arg2))
            }

            Method (WMAC, 3, NotSerialized)
            {
                P80H = 0xAC
                WLMP = One
                WMID = One
                Return (WH15 (Arg1, Arg2))
            }
        }
    }

    Scope (\_SB.AMW0)
    {
        Name (WQDD, Buffer (0x0560)
        {
            /* 0000 */  0x46, 0x4F, 0x4D, 0x42, 0x01, 0x00, 0x00, 0x00,  // FOMB....
            /* 0008 */  0x50, 0x05, 0x00, 0x00, 0x70, 0x1D, 0x00, 0x00,  // P...p...
            /* 0010 */  0x44, 0x53, 0x00, 0x01, 0x1A, 0x7D, 0xDA, 0x54,  // DS...}.T
            /* 0018 */  0x18, 0xCB, 0x8D, 0x00, 0x01, 0x06, 0x18, 0x42,  // .......B
            /* 0020 */  0x10, 0x09, 0x10, 0x8A, 0xE7, 0x80, 0x42, 0x04,  // ......B.
            /* 0028 */  0x0A, 0x0D, 0xA1, 0x40, 0x30, 0x28, 0x38, 0x4B,  // ...@0(8K
            /* 0030 */  0x82, 0x90, 0x0B, 0x26, 0x26, 0x40, 0x08, 0x84,  // ...&&@..
            /* 0038 */  0x24, 0x0A, 0x30, 0x2F, 0x40, 0xB7, 0x00, 0xC3,  // $.0/@...
            /* 0040 */  0x02, 0x6C, 0x0B, 0x30, 0x2D, 0xC0, 0x31, 0x90,  // .l.0-.1.
            /* 0048 */  0xFA, 0xF7, 0x87, 0x28, 0x0D, 0x44, 0x22, 0x20,  // ...(.D" 
            /* 0050 */  0xA9, 0x14, 0x08, 0x09, 0x15, 0xA0, 0x5C, 0x80,  // ......\.
            /* 0058 */  0x6F, 0x01, 0xDA, 0x11, 0x25, 0x59, 0x80, 0x65,  // o...%Y.e
            /* 0060 */  0x18, 0x11, 0xD8, 0x2B, 0x32, 0x41, 0xE3, 0x04,  // ...+2A..
            /* 0068 */  0xE5, 0x0C, 0x03, 0x05, 0x6F, 0xC0, 0x36, 0x05,  // ....o.6.
            /* 0070 */  0x98, 0x1C, 0x04, 0x95, 0x3D, 0x08, 0x94, 0x0C,  // ....=...
            /* 0078 */  0x08, 0x79, 0x14, 0x60, 0x15, 0x4E, 0xD3, 0x49,  // .y.`.N.I
            /* 0080 */  0x60, 0xF7, 0x73, 0x91, 0x30, 0x18, 0x19, 0x13,  // `.s.0...
            /* 0088 */  0xA0, 0x50, 0x80, 0x46, 0x01, 0xDE, 0x40, 0x64,  // .P.F..@d
            /* 0090 */  0x4B, 0x80, 0x41, 0x01, 0xE2, 0x04, 0x28, 0x83,  // K.A...(.
            /* 0098 */  0x12, 0x4A, 0xB8, 0x83, 0x69, 0x4D, 0x80, 0x39,  // .J..iM.9
            /* 00A0 */  0x28, 0x82, 0x56, 0x1B, 0x98, 0x50, 0x3A, 0x03,  // (.V..P:.
            /* 00A8 */  0x12, 0x48, 0xAC, 0x16, 0xC1, 0x05, 0x13, 0x3B,  // .H.....;
            /* 00B0 */  0x6A, 0x94, 0x40, 0xD1, 0xDB, 0x1F, 0x04, 0x09,  // j.@.....
            /* 00B8 */  0xA7, 0x00, 0xA2, 0x06, 0x10, 0x45, 0x1A, 0x0D,  // .....E..
            /* 00C0 */  0x6A, 0x44, 0x09, 0x0E, 0xCC, 0xA3, 0x39, 0xD5,  // jD....9.
            /* 00C8 */  0xCE, 0x05, 0x48, 0x9F, 0xAB, 0x40, 0x8E, 0xF5,  // ..H..@..
            /* 00D0 */  0x34, 0xEA, 0x1C, 0x2E, 0x01, 0x49, 0x60, 0xAC,  // 4....I`.
            /* 00D8 */  0x04, 0xB7, 0xEE, 0x21, 0xE2, 0x5D, 0x03, 0x6A,  // ...!.].j
            /* 00E0 */  0xE2, 0x87, 0xC8, 0x04, 0xC1, 0xA1, 0x86, 0xE8,  // ........
            /* 00E8 */  0xF1, 0x86, 0x3B, 0x81, 0xA3, 0x3E, 0x12, 0x06,  // ..;..>..
            /* 00F0 */  0x71, 0x50, 0x47, 0x83, 0x39, 0x07, 0xD8, 0xE1,  // qPG.9...
            /* 00F8 */  0x64, 0x34, 0xE3, 0x52, 0x05, 0x98, 0x1D, 0xBA,  // d4.R....
            /* 0100 */  0x46, 0x96, 0xE0, 0x78, 0x0C, 0x7D, 0xF6, 0xE7,  // F..x.}..
            /* 0108 */  0xD3, 0x33, 0x24, 0x91, 0x3F, 0x08, 0xD4, 0xC8,  // .3$.?...
            /* 0110 */  0x0C, 0xED, 0xA1, 0x9E, 0x56, 0xCC, 0x90, 0x4F,  // ....V..O
            /* 0118 */  0x01, 0x87, 0xC5, 0xC4, 0x42, 0x68, 0x93, 0x1A,  // ....Bh..
            /* 0120 */  0x0F, 0xC4, 0xFF, 0xFF, 0x78, 0xC0, 0xA3, 0xF8,  // ....x...
            /* 0128 */  0x68, 0x20, 0x84, 0x57, 0x82, 0xD8, 0x1E, 0x50,  // h .W...P
            /* 0130 */  0x82, 0x01, 0x21, 0xE4, 0x64, 0x3C, 0xA8, 0x51,  // ..!.d<.Q
            /* 0138 */  0x18, 0x35, 0xDC, 0x61, 0x1C, 0xB5, 0x8F, 0x0F,  // .5.a....
            /* 0140 */  0x3A, 0x3C, 0x50, 0x51, 0xC3, 0xA6, 0x67, 0x06,  // :<PQ..g.
            /* 0148 */  0x7E, 0x5C, 0x60, 0xE7, 0x82, 0x98, 0x8F, 0x00,  // ~\`.....
            /* 0150 */  0x1E, 0xC9, 0x09, 0xF9, 0x38, 0xE1, 0x81, 0xC1,  // ....8...
            /* 0158 */  0x07, 0xC4, 0x7B, 0x9F, 0x32, 0x19, 0xC1, 0x99,  // ..{.2...
            /* 0160 */  0x7A, 0x80, 0xE0, 0xB0, 0x3E, 0x7C, 0x02, 0xFC,  // z...>|..
            /* 0168 */  0xB2, 0xF0, 0xB0, 0x90, 0xC0, 0xF7, 0x07, 0x03,  // ........
            /* 0170 */  0xE3, 0x46, 0x68, 0xBF, 0x02, 0x10, 0x82, 0x97,  // .Fh.....
            /* 0178 */  0x79, 0x02, 0x90, 0x53, 0x04, 0x8D, 0xCD, 0xD0,  // y..S....
            /* 0180 */  0x4F, 0x03, 0x2F, 0x0E, 0xE1, 0x83, 0x47, 0x38,  // O./...G8
            /* 0188 */  0xDF, 0x03, 0x38, 0x85, 0xC7, 0x00, 0x0F, 0xC1,  // ..8.....
            /* 0190 */  0x04, 0x16, 0x39, 0x02, 0x94, 0x98, 0x11, 0xA0,  // ..9.....
            /* 0198 */  0x8E, 0x0D, 0x27, 0x70, 0x3C, 0x61, 0x8F, 0xE0,  // ..'p<a..
            /* 01A0 */  0x78, 0xA2, 0x9C, 0xC4, 0x01, 0xF9, 0xA8, 0x61,  // x......a
            /* 01A8 */  0x84, 0xE0, 0xE5, 0x9E, 0x38, 0x88, 0xE6, 0x71,  // ....8..q
            /* 01B0 */  0x6A, 0x16, 0xEF, 0x00, 0x87, 0xC0, 0xC6, 0x84,  // j.......
            /* 01B8 */  0x3B, 0x40, 0x78, 0x08, 0x7C, 0x00, 0x8F, 0x1A,  // ;@x.|...
            /* 01C0 */  0xE7, 0x67, 0xA5, 0xB3, 0x42, 0x9E, 0x3B, 0xF8,  // .g..B.;.
            /* 01C8 */  0x98, 0xB0, 0x03, 0xE0, 0xD2, 0x0F, 0x27, 0x28,  // ......'(
            /* 01D0 */  0xB1, 0xE7, 0x13, 0x50, 0xFC, 0xFF, 0xCF, 0x27,  // ...P...'
            /* 01D8 */  0xC0, 0x1E, 0xE4, 0x99, 0xE4, 0xED, 0xE4, 0x68,  // .......h
            /* 01E0 */  0x9E, 0x4B, 0x1E, 0x48, 0x9E, 0x48, 0x9E, 0x4F,  // .K.H.H.O
            /* 01E8 */  0x8C, 0xF3, 0x66, 0xF2, 0x64, 0x10, 0xE1, 0xF9,  // ..f.d...
            /* 01F0 */  0xC4, 0xD7, 0x14, 0x23, 0x44, 0x09, 0x19, 0xE8,  // ...#D...
            /* 01F8 */  0xE1, 0x24, 0x42, 0x94, 0x70, 0x81, 0xC2, 0x1A,  // .$B.p...
            /* 0200 */  0x21, 0xC8, 0x63, 0xC1, 0x09, 0x1F, 0x76, 0xAC,  // !.c...v.
            /* 0208 */  0x40, 0x61, 0x9E, 0x4F, 0x98, 0xF0, 0xA7, 0x86,  // @a.O....
            /* 0210 */  0x2C, 0x9C, 0x4F, 0x00, 0xBA, 0xFC, 0xFF, 0xCF,  // ,.O.....
            /* 0218 */  0x27, 0x80, 0x33, 0x81, 0xE7, 0x13, 0x90, 0x0E,  // '.3.....
            /* 0220 */  0x8F, 0x1F, 0x4F, 0x80, 0xC9, 0x08, 0xB8, 0x16,  // ..O.....
            /* 0228 */  0x13, 0x87, 0x2F, 0xD4, 0xE3, 0xC0, 0xA7, 0x11,  // ../.....
            /* 0230 */  0x40, 0xCE, 0x09, 0xE4, 0xFD, 0xE3, 0x38, 0x9F,  // @.....8.
            /* 0238 */  0x44, 0x7C, 0xF7, 0xF2, 0xFF, 0xFF, 0xE6, 0xE5,  // D|......
            /* 0240 */  0x83, 0xC8, 0x1B, 0xC8, 0xC1, 0x3E, 0x8D, 0xB0,  // .....>..
            /* 0248 */  0x51, 0x05, 0x33, 0xCA, 0xE9, 0x47, 0x88, 0xFA,  // Q.3..G..
            /* 0250 */  0x52, 0x62, 0xC4, 0x08, 0xC1, 0x42, 0x05, 0x8A,  // Rb...B..
            /* 0258 */  0x11, 0x35, 0xB2, 0x61, 0x23, 0xC4, 0x79, 0xF8,  // .5.a#.y.
            /* 0260 */  0xA2, 0x0F, 0x06, 0x0D, 0xD5, 0xA7, 0x11, 0x80,  // ........
            /* 0268 */  0x1F, 0xA7, 0x09, 0xDC, 0xE9, 0x02, 0x4C, 0x93,  // ......L.
            /* 0270 */  0x38, 0x80, 0x28, 0x45, 0xC3, 0x68, 0x3A, 0x8F,  // 8.(E.h:.
            /* 0278 */  0x03, 0x01, 0x9F, 0x2F, 0x80, 0x89, 0xE2, 0x97,  // .../....
            /* 0280 */  0x9E, 0xCE, 0x27, 0xFE, 0xFF, 0xAB, 0x05, 0x91,  // ..'.....
            /* 0288 */  0x8D, 0xB5, 0x7A, 0x58, 0x34, 0xF3, 0x03, 0x48,  // ..zX4..H
            /* 0290 */  0xF0, 0xC5, 0x03, 0x6B, 0xD8, 0x27, 0x79, 0x16,  // ...k.'y.
            /* 0298 */  0x27, 0x99, 0x60, 0x56, 0x28, 0xC1, 0x7A, 0xD8,  // '.`V(.z.
            /* 02A0 */  0x4E, 0x09, 0xA3, 0x04, 0x24, 0x1A, 0x8E, 0xA1,  // N...$...
            /* 02A8 */  0xAD, 0x19, 0x46, 0x70, 0x06, 0xF1, 0x79, 0xC8,  // ..Fp..y.
            /* 02B0 */  0x21, 0xCE, 0x31, 0x50, 0x8E, 0x0C, 0x1E, 0xC5,  // !.1P....
            /* 02B8 */  0x59, 0x3D, 0x07, 0x78, 0x8C, 0x8F, 0x0B, 0x6C,  // Y=.x...l
            /* 02C0 */  0x7C, 0x3E, 0x08, 0xF0, 0xC3, 0xA0, 0x6F, 0x06,  // |>....o.
            /* 02C8 */  0x46, 0xB6, 0x9A, 0xD3, 0x0C, 0x0A, 0xCC, 0xC7,  // F.......
            /* 02D0 */  0x0B, 0x4E, 0x50, 0xD7, 0xCD, 0x05, 0x64, 0x43,  // .NP...dC
            /* 02D8 */  0x82, 0x79, 0x10, 0x38, 0x24, 0x30, 0x4F, 0xD5,  // .y.8$0O.
            /* 02E0 */  0x43, 0x02, 0x1E, 0xE0, 0x87, 0x04, 0xE6, 0x2B,  // C......+
            /* 02E8 */  0x81, 0x87, 0x04, 0x2C, 0xFE, 0xFF, 0xA8, 0x07,  // ...,....
            /* 02F0 */  0x71, 0x48, 0x60, 0x46, 0xF2, 0x90, 0xC0, 0xA6,  // qH`F....
            /* 02F8 */  0xEF, 0xC8, 0x01, 0x0A, 0x20, 0xDF, 0x30, 0x7C,  // .... .0|
            /* 0300 */  0xDC, 0x7B, 0xCA, 0x60, 0x63, 0x78, 0xE2, 0x33,  // .{.`cx.3
            /* 0308 */  0x9A, 0xD1, 0xB9, 0xC4, 0xE5, 0xE8, 0x42, 0xC1,  // ......B.
            /* 0310 */  0x45, 0xC1, 0xE8, 0x58, 0x60, 0x10, 0x4F, 0xCB,  // E..X`.O.
            /* 0318 */  0x51, 0xA6, 0x8A, 0x9E, 0x89, 0x7D, 0x9E, 0x42,  // Q....}.B
            /* 0320 */  0xC8, 0x89, 0x82, 0x5F, 0xDD, 0x74, 0x9F, 0x81,  // ..._.t..
            /* 0328 */  0x76, 0xF7, 0x08, 0xEA, 0x8B, 0x0A, 0x83, 0xF3,  // v.......
            /* 0330 */  0x64, 0x39, 0x9C, 0xAF, 0x14, 0xFC, 0xAE, 0xE3,  // d9......
            /* 0338 */  0xCB, 0x15, 0xF8, 0x46, 0x05, 0xF7, 0x50, 0xC1,  // ...F..P.
            /* 0340 */  0x46, 0x05, 0xF6, 0xEB, 0x88, 0x47, 0x05, 0xD6,  // F....G..
            /* 0348 */  0xFF, 0xFF, 0xA8, 0x60, 0x9D, 0x2B, 0xD8, 0xA8,  // ...`.+..
            /* 0350 */  0xC0, 0x7E, 0x26, 0xF0, 0xA8, 0x80, 0xCB, 0xD1,  // .~&.....
            /* 0358 */  0x82, 0x8D, 0x0A, 0xEC, 0x1E, 0x46, 0x05, 0xCA,  // .....F..
            /* 0360 */  0x20, 0xD7, 0x0F, 0x28, 0xD0, 0x8F, 0x96, 0xAF,  //  ..(....
            /* 0368 */  0x40, 0x0F, 0x41, 0x8F, 0x51, 0x1E, 0x14, 0xB8,  // @.A.Q...
            /* 0370 */  0x61, 0x7C, 0xDF, 0x03, 0x4E, 0x17, 0x10, 0x98,  // a|..N...
            /* 0378 */  0xF0, 0x18, 0xC1, 0x47, 0x18, 0xF2, 0xFF, 0x27,  // ...G...'
            /* 0380 */  0x28, 0x6B, 0x5C, 0xA8, 0xFB, 0x8A, 0xAF, 0x72,  // (k\....r
            /* 0388 */  0xEC, 0x3A, 0x85, 0xBB, 0x2A, 0x62, 0x60, 0x3D,  // .:..*b`=
            /* 0390 */  0x52, 0x0E, 0x6B, 0xB4, 0xB0, 0x07, 0xFC, 0xA6,  // R.k.....
            /* 0398 */  0xE5, 0x63, 0x9A, 0x67, 0x66, 0x8C, 0xB0, 0x1E,  // .c.gf...
            /* 03A0 */  0xAD, 0x95, 0x92, 0xD2, 0x2B, 0x9F, 0x23, 0xDD,  // ....+.#.
            /* 03A8 */  0xFA, 0x00, 0x41, 0x73, 0x79, 0x10, 0x78, 0xCE,  // ..Asy.x.
            /* 03B0 */  0x7B, 0x4B, 0x78, 0x73, 0xF7, 0x59, 0xC2, 0xC7,  // {Kxs.Y..
            /* 03B8 */  0xBD, 0xC7, 0x82, 0x97, 0x80, 0x97, 0x81, 0xF7,  // ........
            /* 03C0 */  0x92, 0x57, 0x5A, 0x76, 0xED, 0xF3, 0xAD, 0xCF,  // .WZv....
            /* 03C8 */  0x48, 0x0F, 0x80, 0x46, 0x09, 0x12, 0x23, 0xE6,  // H..F..#.
            /* 03D0 */  0xFB, 0x89, 0x91, 0x1F, 0x6D, 0x7D, 0x69, 0xF0,  // ....m}i.
            /* 03D8 */  0xBD, 0x2F, 0xC6, 0x5B, 0x1F, 0x8B, 0x77, 0xEB,  // ./.[..w.
            /* 03E0 */  0x03, 0x44, 0xFD, 0xFF, 0x6F, 0x7D, 0xC0, 0xFE,  // .D..o}..
            /* 03E8 */  0x72, 0xF1, 0xD6, 0x07, 0x1C, 0x30, 0x23, 0xBE,  // r....0#.
            /* 03F0 */  0xF6, 0x01, 0x93, 0x34, 0x2B, 0xD0, 0x59, 0xC3,  // ...4+.Y.
            /* 03F8 */  0x49, 0x40, 0x74, 0xED, 0xC3, 0xE9, 0x01, 0xD2,  // I@t.....
            /* 0400 */  0xB5, 0x0F, 0xAF, 0x03, 0x96, 0x8E, 0xDB, 0x0A,  // ........
            /* 0408 */  0x60, 0x94, 0xE4, 0x58, 0x85, 0xD2, 0x7E, 0xAC,  // `..X..~.
            /* 0410 */  0xA2, 0x20, 0x3E, 0xCE, 0xF8, 0xDA, 0x07, 0x58,  // . >....X
            /* 0418 */  0xF9, 0xFF, 0x5F, 0xFB, 0x00, 0x26, 0x0E, 0x09,  // .._..&..
            /* 0420 */  0xE6, 0xF5, 0xE2, 0x09, 0xC7, 0x43, 0x02, 0xEB,  // .....C..
            /* 0428 */  0x8D, 0xC6, 0x43, 0x82, 0xFB, 0xFF, 0x1F, 0x34,  // ..C....4
            /* 0430 */  0xD8, 0x86, 0x04, 0xE6, 0x8B, 0x9D, 0xAF, 0x8E,  // ........
            /* 0438 */  0xC0, 0x59, 0xF6, 0x82, 0x75, 0x29, 0xE1, 0x42,  // .Y..u).B
            /* 0440 */  0x61, 0x74, 0xB4, 0x30, 0x88, 0x01, 0x7D, 0x75,  // at.0..}u
            /* 0448 */  0x04, 0x7E, 0x17, 0x3E, 0xE0, 0x73, 0x75, 0x04,  // .~.>.su.
            /* 0450 */  0x0E, 0x17, 0x3E, 0xFC, 0xFF, 0xFF, 0xEA, 0x08,  // ..>.....
            /* 0458 */  0x38, 0xB8, 0xF1, 0x81, 0xF3, 0xEA, 0x08, 0xFC,  // 8.......
            /* 0460 */  0x4C, 0x5C, 0x1D, 0x01, 0x1D, 0x2A, 0x46, 0x0E,  // L\...*F.
            /* 0468 */  0x74, 0x4E, 0x31, 0x8C, 0xE0, 0xFF, 0x7F, 0x54,  // tN1....T
            /* 0470 */  0xE0, 0x06, 0xF6, 0xF1, 0x00, 0xD8, 0x8C, 0x0A,  // ........
            /* 0478 */  0x18, 0x9C, 0x06, 0x7C, 0x09, 0x05, 0xBC, 0x2A,  // ...|...*
            /* 0480 */  0xB4, 0xE9, 0x53, 0xA3, 0x51, 0xAB, 0x06, 0x65,  // ..S.Q..e
            /* 0488 */  0x6A, 0x94, 0x69, 0x50, 0xAB, 0x4F, 0xA5, 0xC6,  // j.iP.O..
            /* 0490 */  0x8C, 0x5D, 0x29, 0x13, 0x8C, 0xB1, 0x02, 0x8D,  // .]).....
            /* 0498 */  0xC5, 0x22, 0x96, 0x23, 0x10, 0x87, 0x04, 0xA1,  // .".#....
            /* 04A0 */  0x22, 0x1F, 0x43, 0x02, 0x71, 0x44, 0x10, 0x1A,  // ".C.qD..
            /* 04A8 */  0xE1, 0x4D, 0x23, 0x10, 0xC7, 0x5B, 0x9B, 0x40,  // .M#..[.@
            /* 04B0 */  0x2C, 0xEE, 0xA1, 0x21, 0x10, 0xFF, 0xFF, 0x83,  // ,..!....
            /* 04B8 */  0x3C, 0x23, 0x64, 0x04, 0x44, 0xA9, 0x40, 0x74,  // <#d.D.@t
            /* 04C0 */  0x4B, 0x22, 0x6B, 0x12, 0x90, 0x95, 0x81, 0x08,  // K"k.....
            /* 04C8 */  0xC8, 0x81, 0x80, 0x68, 0x3A, 0x20, 0x2A, 0xEA,  // ...h: *.
            /* 04D0 */  0x21, 0x20, 0x20, 0x2B, 0x04, 0x11, 0x90, 0xD5,  // !  +....
            /* 04D8 */  0xD8, 0x00, 0x62, 0xDA, 0x40, 0x04, 0xE4, 0x5C,  // ..b.@..\
            /* 04E0 */  0x40, 0x34, 0x25, 0x10, 0x55, 0xA8, 0x03, 0x88,  // @4%.U...
            /* 04E8 */  0xE9, 0x05, 0x11, 0x90, 0xB3, 0x02, 0xD1, 0xE4,  // ........
            /* 04F0 */  0x40, 0x54, 0xB3, 0x0F, 0x20, 0x96, 0x00, 0x44,  // @T.. ..D
            /* 04F8 */  0x40, 0x4E, 0x4A, 0x23, 0x10, 0xEB, 0x54, 0x02,  // @NJ#..T.
            /* 0500 */  0xC2, 0x52, 0xBD, 0x1D, 0x04, 0xE8, 0x88, 0x20,  // .R..... 
            /* 0508 */  0x02, 0xB2, 0xB2, 0x2F, 0xAB, 0x80, 0x2C, 0x13,  // .../..,.
            /* 0510 */  0x44, 0x40, 0x4E, 0x07, 0x44, 0xA3, 0x02, 0x51,  // D@N.D..Q
            /* 0518 */  0x85, 0x56, 0x80, 0x98, 0x5C, 0x10, 0x01, 0x39,  // .V..\..9
            /* 0520 */  0x25, 0x10, 0x8D, 0x0C, 0x44, 0x95, 0x6A, 0x01,  // %...D.j.
            /* 0528 */  0x62, 0xB2, 0x41, 0x04, 0x64, 0x89, 0x5E, 0x80,  // b.A.d.^.
            /* 0530 */  0x98, 0x60, 0x10, 0x01, 0x39, 0x2C, 0x10, 0x8D,  // .`..9,..
            /* 0538 */  0x0E, 0x44, 0x65, 0xBF, 0x0A, 0x04, 0xE4, 0x10,  // .De.....
            /* 0540 */  0x20, 0x3A, 0x25, 0x10, 0x33, 0x40, 0x4C, 0x0E,  //  :%.3@L.
            /* 0548 */  0x88, 0x0E, 0x00, 0x04, 0x88, 0xC6, 0x02, 0xA2,  // ........
            /* 0550 */  0x92, 0xFE, 0x5B, 0x02, 0xB2, 0x40, 0x10, 0x01,  // ..[..@..
            /* 0558 */  0x39, 0x1C, 0x10, 0x8D, 0x0A, 0x44, 0xFF, 0xFF   // 9....D..
        })
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x58), 
            WHKE,   8
        }

        Method (XWEV, 1, NotSerialized)
        {
            Local0 = 0xFF
            Local1 = Zero
            Local2 = Zero
            Local6 = Zero
            Local7 = 0xFF
            If ((Arg0 == 0x2C))
            {
                If (\ECOK)
                {
                    Local7 = WHKE /* \_SB_.PC00.LPCB.EC0_.WHKE */
                }
                Else
                {
                    Local7 = RBEC (0x58)
                }

                If ((Local7 == Zero))
                {
                    If ((FANF == 0x15))
                    {
                        DTPJ (One)
                    }

                    FANF = Zero
                }
                ElseIf ((Local7 == 0x64))
                {
                    Local0 = One
                    Local1 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x08))
                {
                    Local0 = One
                    Local1 = 0x02
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x09))
                {
                    Local0 = One
                    Local1 = 0x03
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x12))
                {
                    Local0 = One
                    Local1 = 0x05
                    Local2 = 0x0A
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x18))
                {
                    Local0 = One
                    Local1 = 0x05
                    Local2 = 0x05
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0A))
                {
                    Local0 = One
                    Local1 = 0x05
                    Local2 = Zero
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x1B))
                {
                    Local0 = One
                    Local1 = 0x05
                    Local2 = 0x80
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x03))
                {
                    Local0 = One
                    Local1 = 0x06
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x04))
                {
                    Local0 = One
                    Local1 = 0x06
                    Local2 = Zero
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x02))
                {
                    Local0 = One
                    Local1 = 0x07
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == One))
                {
                    Local0 = One
                    Local1 = 0x07
                    Local2 = Zero
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x05))
                {
                    Local0 = One
                    Local1 = 0x09
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x06))
                {
                    Local0 = One
                    Local1 = 0x09
                    Local2 = Zero
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0B))
                {
                    Local0 = One
                    Local1 = 0x10
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0D))
                {
                    Local0 = One
                    Local1 = 0x11
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0E))
                {
                    Local0 = One
                    Local1 = 0x12
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0F))
                {
                    Local0 = One
                    Local1 = 0x13
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x10))
                {
                    Local0 = One
                    Local1 = 0x14
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x11))
                {
                    Local0 = One
                    Local1 = 0x15
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x0C))
                {
                    Local0 = One
                    Local1 = 0x16
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x16))
                {
                    Local0 = One
                    Local1 = 0x18
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x17))
                {
                    Local0 = One
                    Local1 = 0x19
                    Local2 = One
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x1A))
                {
                    Local0 = One
                    Local1 = 0x1A
                    Local2 = Zero
                    Local6 = 0x20
                }
                ElseIf ((Local7 == 0x19))
                {
                    Local0 = 0x04
                    Local1 = One
                    Local2 = One
                    Local6 = 0x20
                }
            }
            ElseIf ((Arg0 == 0x3E))
            {
                Local0 = One
                Local1 = 0x04
                Local6 = 0x20
            }

            AWD0 = Local0
            AWD1 = Local1
            AWD2 = Local2
            AWD6 = Local6
            If ((Local0 != 0xFF))
            {
                If (CondRefOf (\_SB.PC00.WMID.EVBU))
                {
                    \_SB.PC00.WMID.CLBU (Zero, 0x08)
                    \_SB.PC00.WMID.EVBU [Zero] = Local0
                    \_SB.PC00.WMID.EVBU [One] = Local1
                    \_SB.PC00.WMID.EVBU [0x02] = Local2
                    If ((Local1 == 0x16))
                    {
                        DTPJ (0x2C)
                    }
                    ElseIf ((Local1 == 0x0F))
                    {
                        DTPJ (0x2C)
                    }

                    Notify (\_SB.PC00.WMID, Local6)
                }
            }
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Method (WWED, 1, NotSerialized)
        {
            If (CondRefOf (\_SB.PC00.WMID.EVBU))
            {
                P80H = Arg0
                If ((Arg0 == 0x20))
                {
                    Return (\_SB.PC00.WMID.EVBU) /* External reference */
                }
                ElseIf ((Arg0 == 0x21))
                {
                    Return (\_SB.PC00.WMID.EVBU) /* External reference */
                }
                ElseIf ((Arg0 == 0x22))
                {
                    Return (\_SB.PC00.WMID.EVBU) /* External reference */
                }
                ElseIf ((Arg0 == 0x23))
                {
                    Return (\_SB.PC00.WMID.EVBU) /* External reference */
                }
            }
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Field (RAM, ByteAcc, Lock, Preserve)
        {
            Offset (0x6A), 
            TUBO,   8
        }

        Method (DTPJ, 1, Serialized)
        {
            Local0 = 0xFF
            Local6 = 0xFF
            Local1 = 0xFF
            Local2 = Zero
            Local3 = Zero
            If ((Arg0 == Zero))
            {
                Local0 = FAMD /* \FAMD */
            }
            ElseIf ((Arg0 == 0x2C))
            {
                If (\ECOK)
                {
                    Local0 = TUBO /* \_SB_.PC00.LPCB.EC0_.TUBO */
                }
                Else
                {
                    Local0 = RBEC (0x6A)
                }

                FAMD = Local0
                If (CondRefOf (\_SB.PC00.WMID.EVBU))
                {
                    Local6 = Local0
                    If ((Local6 == Zero))
                    {
                        Local6 = 0x03
                    }

                    \_SB.PC00.WMID.EVBU [0x02] = Local6
                }
            }
            ElseIf ((Arg0 == One))
            {
                Local0 = FAMD /* \FAMD */
            }

            If ((Local0 != 0xFF))
            {
                If ((Local0 == One))
                {
                    If (SKUN)
                    {
                        \ODV0 = 0x0B
                        Local2 = 0x4B
                        Local3 = Zero
                    }
                    Else
                    {
                        \ODV0 = One
                    }
                }
                ElseIf ((Local0 == Zero))
                {
                    If (SKUN)
                    {
                        \ODV0 = 0x0C
                        Local2 = 0x4E
                        Local3 = One
                    }
                    Else
                    {
                        \ODV0 = 0x02
                    }
                }
                ElseIf ((Local0 == 0x02))
                {
                    If (SKUN)
                    {
                        \ODV0 = 0x0D
                        Local2 = 0x4B
                        Local3 = Zero
                    }
                    Else
                    {
                        \ODV0 = 0x03
                    }
                }

                If (CondRefOf (\_SB.IETM))
                {
                    Notify (\_SB.IETM, 0x88) // Device-Specific
                }

                If (CondRefOf (\_SB.PC00.TCPU))
                {
                    Notify (\_SB.PC00.TCPU, 0x83) // Device-Specific Change
                }

                If (SKUN)
                {
                    If (CondRefOf (\_SB.PC00.NTGP))
                    {
                        \_SB.PC00.NTGP (Local2, Local3)
                    }
                }
            }
        }
    }

    Scope (\_SB)
    {
        Device (RBTN)
        {
            Name (_HID, "XMCCA001")  // _HID: Hardware ID
            Method (_INI, 0, NotSerialized)  // _INI: Initialize
            {
                If ((OSYS >= 0x07DF))
                {
                    Notify (RBTN, 0x80) // Status Change
                }
            }

            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((OSYS >= 0x07DF))
                {
                    Return (0x0F)
                }

                Return (Zero)
            }
        }
    }

    Scope (\_SB.PC00.LPCB.EC0)
    {
        OperationRegion (USMB, SystemMemory, 0xFE802210, 0x30)
        Field (USMB, ByteAcc, Lock, Preserve)
        {
            VERS,   16, 
            Offset (0x04), 
            CCI,    32, 
            CTRL,   64, 
            MSGI,   128, 
            MSGO,   128
        }

        Method (_Q79, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            WDBG (0x79)
            Acquire (\_SB.UBTC.UCSM, 0xFFFF)
            \_SB.UBTC.MSGI = \_SB.PC00.LPCB.EC0.MSGI
            \_SB.UBTC.CCI = \_SB.PC00.LPCB.EC0.CCI
            Release (\_SB.UBTC.UCSM)
            Notify (\_SB.UBTC, 0x80) // Status Change
        }
    }

    Scope (\_SB)
    {
        Device (UBTC)
        {
            Name (_HID, EisaId ("USBC000"))  // _HID: Hardware ID
            Name (_CID, EisaId ("PNP0CA0"))  // _CID: Compatible ID
            Name (_UID, Zero)  // _UID: Unique ID
            Name (_DDN, "USB Type C")  // _DDN: DOS Device Name
            Name (_ADR, Zero)  // _ADR: Address
            Name (_DEP, Package (0x01)  // _DEP: Dependencies
            {
                \_SB.PC00.LPCB.EC0, 
            })
            Mutex (UCSM, 0x00)
            Name (CRS, Buffer (0x0E)
            {
                /* 0000 */  0x86, 0x09, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00,  // ........
                /* 0008 */  0x00, 0x10, 0x00, 0x00, 0x79, 0x00               // ....y.
            })
            Method (_CRS, 0, Serialized)  // _CRS: Current Resource Settings
            {
                CreateDWordField (CRS, 0x04, CBAS)
                CBAS = UCBA /* \UCBA */
                Return (CRS) /* \_SB_.UBTC.CRS_ */
            }

            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((UCMS == One))
                {
                    Return (0x0F)
                }

                Return (Zero)
            }

            Method (TPLD, 2, Serialized)
            {
                Name (PCKG, Package (0x01)
                {
                    Buffer (0x10){}
                })
                CreateField (DerefOf (PCKG [Zero]), Zero, 0x07, REV)
                REV = One
                CreateField (DerefOf (PCKG [Zero]), 0x40, One, VISI)
                VISI = Arg0
                CreateField (DerefOf (PCKG [Zero]), 0x57, 0x08, GPOS)
                GPOS = Arg1
                CreateField (DerefOf (PCKG [Zero]), 0x4A, 0x04, SHAP)
                SHAP = One
                CreateField (DerefOf (PCKG [Zero]), 0x20, 0x10, WID)
                WID = 0x08
                CreateField (DerefOf (PCKG [Zero]), 0x30, 0x10, HGT)
                HGT = 0x03
                Return (PCKG) /* \_SB_.UBTC.TPLD.PCKG */
            }

            Method (TUPC, 1, Serialized)
            {
                Name (PCKG, Package (0x04)
                {
                    One, 
                    Zero, 
                    Zero, 
                    Zero
                })
                PCKG [One] = Arg0
                Return (PCKG) /* \_SB_.UBTC.TUPC.PCKG */
            }

            Device (CR01)
            {
                Name (_ADR, Zero)  // _ADR: Address
                Method (_PLD, 0, NotSerialized)  // _PLD: Physical Location of Device
                {
                    Return (TPLD (One, One))
                }

                Method (_UPC, 0, NotSerialized)  // _UPC: USB Port Capabilities
                {
                    Return (TUPC (0x09))
                }
            }

            Device (CR02)
            {
                Name (_ADR, One)  // _ADR: Address
                Method (_PLD, 0, NotSerialized)  // _PLD: Physical Location of Device
                {
                    Return (TPLD (One, 0x02))
                }

                Method (_UPC, 0, NotSerialized)  // _UPC: USB Port Capabilities
                {
                    Return (TUPC (0x09))
                }
            }

            Device (CR03)
            {
                Name (_ADR, 0x02)  // _ADR: Address
                Method (_PLD, 0, NotSerialized)  // _PLD: Physical Location of Device
                {
                    Return (TPLD (One, 0x03))
                }

                Method (_UPC, 0, NotSerialized)  // _UPC: USB Port Capabilities
                {
                    Return (TUPC (0x09))
                }
            }

            OperationRegion (USBC, SystemMemory, UCBA, 0x30)
            Field (USBC, ByteAcc, Lock, Preserve)
            {
                VERS,   16, 
                Offset (0x04), 
                CCI,    32, 
                CTRL,   64, 
                MSGI,   128, 
                MSGO,   128
            }

            Method (_DSM, 4, Serialized)  // _DSM: Device-Specific Method
            {
                If ((Arg0 == ToUUID ("6f8398c2-7ca4-11e4-ad36-631042b5008f") /* Unknown UUID */))
                {
                    Switch (ToInteger (Arg2))
                    {
                        Case (Zero)
                        {
                            Return (Buffer (One)
                            {
                                 0x0F                                             // .
                            })
                        }
                        Case (One)
                        {
                            Acquire (UCSM, 0xFFFF)
                            \_SB.PC00.LPCB.EC0.MSGO = \_SB.UBTC.MSGO
                            \_SB.PC00.LPCB.EC0.CTRL = \_SB.UBTC.CTRL
                            If (\ECOK)
                            {
                                \_SB.PC00.LPCB.EC0.CMD0 = 0x80
                                \_SB.PC00.LPCB.EC0.CMDB = 0xE0
                            }
                            Else
                            {
                                WBEC (0x08, 0x80)
                                WBEC (Zero, 0xE0)
                            }

                            Release (UCSM)
                        }
                        Case (0x02)
                        {
                            Acquire (UCSM, 0xFFFF)
                            \_SB.UBTC.MSGI = \_SB.PC00.LPCB.EC0.MSGI
                            \_SB.UBTC.CCI = \_SB.PC00.LPCB.EC0.CCI
                            Release (UCSM)
                        }
                        Case (0x03)
                        {
                            Return (XDCE) /* External reference */
                        }

                    }
                }

                Return (Buffer (One)
                {
                     0x00                                             // .
                })
            }
        }
    }

    Scope (\_SB.PC00.I2C1)
    {
        Name (HIDG, ToUUID ("3cdff6f7-4267-4555-ad05-b30a3d8938de") /* HID I2C Device */)
        Name (TP7G, ToUUID ("ef87eb82-f951-46da-84ec-14871ac6f84b") /* Unknown UUID */)
        Method (HIDD, 5, Serialized)
        {
            If ((Arg0 == HIDG))
            {
                If ((Arg2 == Zero))
                {
                    If ((Arg1 == One))
                    {
                        Return (Buffer (One)
                        {
                             0x03                                             // .
                        })
                    }
                }

                If ((Arg2 == One))
                {
                    Return (Arg4)
                }
            }

            Return (Buffer (One)
            {
                 0x00                                             // .
            })
        }

        Method (TP7D, 6, Serialized)
        {
            If ((Arg0 == TP7G))
            {
                If ((Arg2 == Zero))
                {
                    If ((Arg1 == One))
                    {
                        Return (Buffer (One)
                        {
                             0x03                                             // .
                        })
                    }
                }

                If ((Arg2 == One))
                {
                    Return (ConcatenateResTemplate (Arg4, Arg5))
                }
            }

            Return (Buffer (One)
            {
                 0x00                                             // .
            })
        }

        Device (TPD0)
        {
            Name (HID2, Zero)
            Name (SBFS, Buffer (0x23)
            {
                /* 0000 */  0x8E, 0x1E, 0x00, 0x01, 0x00, 0x01, 0x02, 0x00,  // ........
                /* 0008 */  0x00, 0x01, 0x06, 0x00, 0x80, 0x1A, 0x06, 0x00,  // ........
                /* 0010 */  0x2C, 0x00, 0x5C, 0x5F, 0x53, 0x42, 0x2E, 0x50,  // ,.\_SB.P
                /* 0018 */  0x43, 0x30, 0x30, 0x2E, 0x49, 0x32, 0x43, 0x31,  // C00.I2C1
                /* 0020 */  0x00, 0x79, 0x00                                 // .y.
            })
            Name (SBFE, Buffer (0x23)
            {
                /* 0000 */  0x8E, 0x1E, 0x00, 0x01, 0x00, 0x01, 0x02, 0x00,  // ........
                /* 0008 */  0x00, 0x01, 0x06, 0x00, 0x80, 0x1A, 0x06, 0x00,  // ........
                /* 0010 */  0x15, 0x00, 0x5C, 0x5F, 0x53, 0x42, 0x2E, 0x50,  // ..\_SB.P
                /* 0018 */  0x43, 0x30, 0x30, 0x2E, 0x49, 0x32, 0x43, 0x31,  // C00.I2C1
                /* 0020 */  0x00, 0x79, 0x00                                 // .y.
            })
            Name (SBFG, Buffer (0x25)
            {
                /* 0000 */  0x8C, 0x20, 0x00, 0x01, 0x00, 0x01, 0x00, 0x12,  // . ......
                /* 0008 */  0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x17, 0x00,  // ........
                /* 0010 */  0x00, 0x19, 0x00, 0x23, 0x00, 0x00, 0x00, 0x00,  // ...#....
                /* 0018 */  0x00, 0x5C, 0x5F, 0x53, 0x42, 0x2E, 0x47, 0x50,  // .\_SB.GP
                /* 0020 */  0x49, 0x30, 0x00, 0x79, 0x00                     // I0.y.
            })
            Name (SBFI, Buffer (0x0B)
            {
                /* 0000 */  0x89, 0x06, 0x00, 0x15, 0x01, 0x00, 0x00, 0x00,  // ........
                /* 0008 */  0x00, 0x79, 0x00                                 // .y.
            })
            CreateWordField (SBFG, 0x17, INT1)
            CreateDWordField (SBFI, 0x05, INT2)
            Name (IRQM, Zero)
            Method (_INI, 0, NotSerialized)  // _INI: Initialize
            {
                If ((OSYS < 0x07DC))
                {
                    SRXO (0x09000003, One)
                }

                INT1 = GNUM (0x09000003)
                INT2 = INUM (0x09000003)
                If ((IRQM == Zero))
                {
                    SHPO (0x09000003, One)
                }
            }

            Method (_HID, 0, NotSerialized)  // _HID: Hardware ID
            {
                Local0 = \_SB.TPTP ()
                If ((Local0 == 0x04))
                {
                    Return ("GXT7863")
                }

                Return ("ELAN230D")
            }

            Name (_CID, "PNP0C50" /* HID Protocol Device (I2C bus) */)  // _CID: Compatible ID
            Name (_UID, 0x02)  // _UID: Unique ID
            Name (_S0W, 0x03)  // _S0W: S0 Device Wake State
            Method (_DSM, 4, Serialized)  // _DSM: Device-Specific Method
            {
                Local0 = \_SB.TPTP ()
                If ((Local0 == 0x04))
                {
                    HID2 = 0x20
                    If ((Arg0 == HIDG))
                    {
                        Return (HIDD (Arg0, Arg1, Arg2, Arg3, HID2))
                    }

                    If ((Arg0 == TP7G))
                    {
                        Return (TP7D (Arg0, Arg1, Arg2, Arg3, SBFS, SBFG))
                    }
                }

                HID2 = One
                If ((Arg0 == HIDG))
                {
                    Return (HIDD (Arg0, Arg1, Arg2, Arg3, HID2))
                }

                If ((Arg0 == TP7G))
                {
                    Return (TP7D (Arg0, Arg1, Arg2, Arg3, SBFE, SBFG))
                }

                Return (Buffer (One)
                {
                     0x00                                             // .
                })
            }

            Method (_STA, 0, NotSerialized)  // _STA: Status
            {
                If ((OSYS >= 0x07DD))
                {
                    If ((TPMD == One))
                    {
                        Local0 = \_SB.TPTP ()
                        If ((Local0 == 0x04))
                        {
                            Return (0x0F)
                        }

                        If ((Local0 == 0x02))
                        {
                            Return (0x0F)
                        }
                    }
                }

                Return (Zero)
            }

            Method (_CRS, 0, NotSerialized)  // _CRS: Current Resource Settings
            {
                If ((OSYS < 0x07DC))
                {
                    Return (SBFI) /* \_SB_.PC00.I2C1.TPD0.SBFI */
                }

                Local0 = \_SB.TPTP ()
                If ((Local0 == 0x04))
                {
                    If ((IRQM == Zero))
                    {
                        Return (ConcatenateResTemplate (SBFS, SBFG))
                    }

                    Return (ConcatenateResTemplate (SBFS, SBFI))
                }

                If ((IRQM == Zero))
                {
                    Return (ConcatenateResTemplate (SBFE, SBFG))
                }

                Return (ConcatenateResTemplate (SBFE, SBFI))
            }
        }
    }
}

