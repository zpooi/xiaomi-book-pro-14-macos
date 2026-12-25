# Build ecdump.efi: a tiny read-only UEFI application that dumps the 256-byte
# ACPI EC RAM via ports 0x62/0x66 using RD_EC (0x80) only.
# Our own code; no third-party binaries. Output: PE32+ EFI application.
# Usage: python -I -X utf8 make_ecdump.py <out.efi>
import struct
import sys


class Asm:
    def __init__(self):
        self.b = bytearray()
        self.labels = {}
        self.patches = []  # (disp_pos, kind, target, note)

    def emit(self, *bs):
        self.b += bytes(bs)

    def label(self, name):
        self.labels[name] = len(self.b)

    def lea_rip(self, modrm_reg, data_name):
        # 48 8D /r  with mod=00 rm=101 (RIP-relative)
        self.emit(0x48, 0x8D, (modrm_reg << 3) | 0x05)
        p = len(self.b)
        self.emit(0, 0, 0, 0)
        self.patches.append((p, 'data', data_name, 'lea regcode %d' % modrm_reg))

    def call_rel(self, label):
        self.emit(0xE8)
        p = len(self.b)
        self.emit(0, 0, 0, 0)
        self.patches.append((p, 'code', label, 'call'))

    def jcc(self, op2, label):
        self.emit(0x0F, op2)
        p = len(self.b)
        self.emit(0, 0, 0, 0)
        self.patches.append((p, 'code', label, 'jcc'))

    def jmp(self, label):
        self.emit(0xE9)
        p = len(self.b)
        self.emit(0, 0, 0, 0)
        self.patches.append((p, 'code', label, 'jmp'))

    def fixup(self, text_rva, data_rva, data_offsets):
        for p, kind, target, note in self.patches:
            if kind == 'code':
                tgt = text_rva + self.labels[target]
            else:
                tgt = data_rva + data_offsets[target]
            disp = tgt - (text_rva + p + 4)
            self.b[p:p + 4] = struct.pack('<i', disp)


def u16z(s):
    return (s + '\0').encode('utf-16le')


def build():
    # ---- data section ----
    data = bytearray()
    offs = {}

    def add(name, blob):
        offs[name] = len(data)
        data.extend(blob)

    add('hexchars', u16z('0123456789ABCDEF'))
    add('hdr', u16z('EC RAM dump 0x00-0xFF via ports 0x62/0x66 (RD_EC 0x80, read-only)'))
    add('nl', u16z('\r\n'))
    add('qstr', u16z('?? '))
    add('donemsg', u16z('\r\nRead-only dump done. Press any key to exit...'))
    add('keybuf', b'\0' * 8)
    add('obuf', b'\0' * 16)

    a = Asm()
    # prologue
    a.emit(0x55)                                    # push rbp
    a.emit(0x48, 0x89, 0xE5)                        # mov rbp, rsp
    a.emit(0x53)                                    # push rbx
    a.emit(0x56)                                    # push rsi
    a.emit(0x57)                                    # push rdi
    a.emit(0x41, 0x54)                              # push r12
    a.emit(0x41, 0x55)                              # push r13
    a.emit(0x41, 0x56)                              # push r14
    a.emit(0x41, 0x57)                              # push r15
    a.emit(0x48, 0x83, 0xEC, 0x28)                  # sub rsp, 0x28
    a.emit(0x49, 0x89, 0xD4)                        # mov r12, rdx   (SystemTable)
    a.emit(0x4D, 0x8B, 0x6C, 0x24, 0x40)            # mov r13, [r12+0x40] (ConOut)
    a.emit(0x4C, 0x89, 0xE9)                        # mov rcx, r13
    a.emit(0x41, 0xFF, 0x55, 0x30)                  # call [r13+0x30]  ClearScreen
    a.lea_rip(6, 'hdr')                             # lea rsi, [rip+hdr]
    a.call_rel('print')
    a.emit(0x45, 0x31, 0xF6)                        # xor r14d, r14d
    a.label('row_loop')
    a.lea_rip(3, 'obuf')                            # lea rbx, [rip+obuf]
    a.emit(0x44, 0x89, 0xF0)                        # mov eax, r14d
    a.emit(0xC1, 0xE8, 0x04)                        # shr eax, 4
    a.emit(0x83, 0xE0, 0x0F)                        # and eax, 0xF
    a.lea_rip(7, 'hexchars')                        # lea rdi, [rip+hexchars]
    a.emit(0x0F, 0xB7, 0x0C, 0x47)                  # movzx ecx, word [rdi+rax*2]
    a.emit(0x66, 0x89, 0x0B)                        # mov [rbx], cx
    a.emit(0x44, 0x89, 0xF0)                        # mov eax, r14d
    a.emit(0x83, 0xE0, 0x0F)                        # and eax, 0xF
    a.emit(0x0F, 0xB7, 0x0C, 0x47)                  # movzx ecx, word [rdi+rax*2]
    a.emit(0x66, 0x89, 0x4B, 0x02)                  # mov [rbx+2], cx
    a.emit(0x66, 0xC7, 0x43, 0x04, 0x3A, 0x00)      # mov word [rbx+4], ':'
    a.emit(0x66, 0xC7, 0x43, 0x06, 0x20, 0x00)      # mov word [rbx+6], ' '
    a.emit(0x66, 0xC7, 0x43, 0x08, 0x00, 0x00)      # mov word [rbx+8], 0
    a.emit(0x48, 0x89, 0xDE)                        # mov rsi, rbx
    a.call_rel('print')
    a.emit(0x41, 0xBF, 0x10, 0x00, 0x00, 0x00)      # mov r15d, 16
    a.label('col_loop')
    a.call_rel('ecread')
    a.jcc(0x82, 'print_q')                          # jc print_q (CF=timeout)
    a.lea_rip(7, 'hexchars')
    a.emit(0x89, 0xC1)                              # mov ecx, eax
    a.emit(0xC1, 0xE9, 0x04)                        # shr ecx, 4
    a.emit(0x83, 0xE1, 0x0F)                        # and ecx, 0xF
    a.emit(0x0F, 0xB7, 0x14, 0x4F)                  # movzx edx, word [rdi+rcx*2]
    a.emit(0x66, 0x89, 0x13)                        # mov [rbx], dx
    a.emit(0x89, 0xC1)                              # mov ecx, eax
    a.emit(0x83, 0xE1, 0x0F)                        # and ecx, 0xF
    a.emit(0x0F, 0xB7, 0x14, 0x4F)                  # movzx edx, word [rdi+rcx*2]
    a.emit(0x66, 0x89, 0x53, 0x02)                  # mov [rbx+2], dx
    a.emit(0x66, 0xC7, 0x43, 0x04, 0x20, 0x00)      # mov word [rbx+4], ' '
    a.emit(0x66, 0xC7, 0x43, 0x06, 0x00, 0x00)      # mov word [rbx+6], 0
    a.emit(0x48, 0x89, 0xDE)                        # mov rsi, rbx
    a.call_rel('print')
    a.jmp('after_byte')
    a.label('print_q')
    a.lea_rip(6, 'qstr')
    a.call_rel('print')
    a.label('after_byte')
    a.emit(0x49, 0xFF, 0xC6)                        # inc r14
    a.emit(0x49, 0xFF, 0xCF)                        # dec r15
    a.jcc(0x85, 'col_loop')                         # jnz col_loop
    a.lea_rip(6, 'nl')
    a.call_rel('print')
    a.emit(0x49, 0x81, 0xFE, 0x00, 0x01, 0x00, 0x00)  # cmp r14, 0x100
    a.jcc(0x82, 'row_loop')                         # jb row_loop
    a.lea_rip(6, 'donemsg')
    a.call_rel('print')
    a.emit(0x49, 0x8B, 0x5C, 0x24, 0x30)            # mov rbx, [r12+0x30] (ConIn)
    a.emit(0x49, 0xC7, 0xC7, 0x00, 0x00, 0x00, 0x08)  # mov r15, 0x08000000
    a.label('waitkey')
    a.emit(0x48, 0x89, 0xD9)                        # mov rcx, rbx
    a.lea_rip(2, 'keybuf')                          # lea rdx, [rip+keybuf]
    a.emit(0xFF, 0x53, 0x08)                        # call [rbx+8] ReadKeyStroke
    a.emit(0x85, 0xC0)                              # test eax, eax
    a.jcc(0x84, 'gotkey')                           # jz gotkey
    a.emit(0xF3, 0x90)                              # pause
    a.emit(0x49, 0xFF, 0xCF)                        # dec r15
    a.jcc(0x85, 'waitkey')                          # jnz waitkey
    a.label('gotkey')
    a.emit(0x31, 0xC0)                              # xor eax, eax
    a.emit(0x48, 0x83, 0xC4, 0x28)                  # add rsp, 0x28
    a.emit(0x41, 0x5F)                              # pop r15
    a.emit(0x41, 0x5E)                              # pop r14
    a.emit(0x41, 0x5D)                              # pop r13
    a.emit(0x41, 0x5C)                              # pop r12
    a.emit(0x5F)                                    # pop rdi
    a.emit(0x5E)                                    # pop rsi
    a.emit(0x5B)                                    # pop rbx
    a.emit(0x5D)                                    # pop rbp
    a.emit(0xC3)                                    # ret
    a.label('print')
    a.emit(0x48, 0x83, 0xEC, 0x28)                  # sub rsp, 0x28
    a.emit(0x4C, 0x89, 0xE9)                        # mov rcx, r13
    a.emit(0x48, 0x89, 0xF2)                        # mov rdx, rsi
    a.emit(0x41, 0xFF, 0x55, 0x08)                  # call [r13+8] OutputString
    a.emit(0x48, 0x83, 0xC4, 0x28)                  # add rsp, 0x28
    a.emit(0xC3)                                    # ret
    a.label('ecread')
    a.emit(0xB9, 0x00, 0x00, 0x04, 0x00)            # mov ecx, 0x40000
    a.label('w1')
    a.emit(0x66, 0xBA, 0x66, 0x00)                  # mov dx, 0x66
    a.emit(0xEC)                                    # in al, dx
    a.emit(0xA8, 0x02)                              # test al, 0x02 (IBF)
    a.jcc(0x84, 'w1d')
    a.emit(0xF3, 0x90)                              # pause
    a.emit(0xFF, 0xC9)                              # dec ecx
    a.jcc(0x85, 'w1')
    a.jmp('ec_timeout')
    a.label('w1d')
    a.emit(0x66, 0xBA, 0x66, 0x00)                  # mov dx, 0x66
    a.emit(0xB0, 0x80)                              # mov al, 0x80 (RD_EC)
    a.emit(0xEE)                                    # out dx, al
    a.emit(0xB9, 0x00, 0x00, 0x04, 0x00)            # mov ecx, 0x40000
    a.label('w2')
    a.emit(0x66, 0xBA, 0x66, 0x00)
    a.emit(0xEC)
    a.emit(0xA8, 0x02)
    a.jcc(0x84, 'w2d')
    a.emit(0xF3, 0x90)
    a.emit(0xFF, 0xC9)
    a.jcc(0x85, 'w2')
    a.jmp('ec_timeout')
    a.label('w2d')
    a.emit(0x66, 0xBA, 0x62, 0x00)                  # mov dx, 0x62
    a.emit(0x44, 0x88, 0xF0)                        # mov al, r14b
    a.emit(0xEE)                                    # out dx, al
    a.emit(0xB9, 0x00, 0x00, 0x10, 0x00)            # mov ecx, 0x100000
    a.label('w3')
    a.emit(0x66, 0xBA, 0x66, 0x00)
    a.emit(0xEC)
    a.emit(0xA8, 0x01)                              # test al, 0x01 (OBF)
    a.jcc(0x85, 'w3d')
    a.emit(0xF3, 0x90)
    a.emit(0xFF, 0xC9)
    a.jcc(0x85, 'w3')
    a.jmp('ec_timeout')
    a.label('w3d')
    a.emit(0x66, 0xBA, 0x62, 0x00)
    a.emit(0xEC)
    a.emit(0x0F, 0xB6, 0xC0)                        # movzx eax, al
    a.emit(0xF8)                                    # clc
    a.emit(0xC3)                                    # ret
    a.label('ec_timeout')
    a.emit(0xF9)                                    # stc
    a.emit(0xC3)                                    # ret

    # ---- layout ----
    TEXT_RVA = 0x1000
    DATA_RVA = 0x2000
    RELOC_RVA = 0x3000
    a.fixup(TEXT_RVA, DATA_RVA, offs)
    code = bytes(a.b)

    def align(x, n):
        return (x + n - 1) // n * n

    text_raw = align(len(code), 0x200)
    data_raw = align(len(data), 0x200)
    reloc = struct.pack('<IIHH', 0, 12, 0, 0)  # one IMAGE_REL_BASED_ABSOLUTE block
    reloc_raw = align(len(reloc), 0x200)

    file_off_text = 0x200
    file_off_data = file_off_text + text_raw
    file_off_reloc = file_off_data + data_raw
    size_of_headers = 0x200
    size_of_image = RELOC_RVA + 0x1000

    # ---- headers ----
    hdr = bytearray(size_of_headers)
    # DOS header
    hdr[0:2] = b'MZ'
    struct.pack_into('<I', hdr, 0x3C, 0x80)
    # PE signature
    hdr[0x80:0x84] = b'PE\0\0'
    # COFF header at 0x84
    struct.pack_into('<HHIIIHH', hdr, 0x84,
                     0x8664, 3, 0, 0, 0, 0xF0, 0x0022)
    # Optional header at 0x98 (0x84 + 20)
    opt = 0x98
    struct.pack_into('<HBBIIIIIQIIHHHHHHIIIIHHQQQQII', hdr, opt,
                     0x20B,        # Magic PE32+
                     1, 0,         # linker version
                     text_raw,     # SizeOfCode
                     data_raw + reloc_raw,  # SizeOfInitializedData
                     0,            # SizeOfUninitializedData
                     TEXT_RVA,     # AddressOfEntryPoint
                     TEXT_RVA,     # BaseOfCode
                     0x100000,     # ImageBase
                     0x1000,       # SectionAlignment
                     0x200,        # FileAlignment
                     0, 0,         # OS version
                     0, 0,         # image version
                     0, 0,         # subsystem version
                     0,            # Win32VersionValue
                     size_of_image,  # SizeOfImage
                     size_of_headers,  # SizeOfHeaders
                     0,            # CheckSum
                     10,           # Subsystem = EFI_APPLICATION
                     0,            # DllCharacteristics
                     0x100000,     # SizeOfStackReserve
                     0x1000,       # SizeOfStackCommit
                     0x100000,     # SizeOfHeapReserve
                     0x1000,       # SizeOfHeapCommit
                     0,            # LoaderFlags
                     16)           # NumberOfRvaAndSizes
    # Data directories at opt + 0x70 (112)
    dd = opt + 0x70
    struct.pack_into('<II', hdr, dd + 5 * 8, RELOC_RVA, len(reloc))
    # Section headers at 0x98 + 0xF0 = 0x188
    sec = 0x188

    def sec_hdr(i, name, vsize, va, rsize, rptr, chars):
        o = sec + i * 40
        hdr[o:o + 8] = name.ljust(8, b'\0')
        struct.pack_into('<IIIIIIHHI', hdr, o + 8,
                         vsize, va, rsize, rptr, 0, 0, 0, 0, chars)

    sec_hdr(0, b'.text', len(code), TEXT_RVA, text_raw, file_off_text, 0x60000020)
    sec_hdr(1, b'.data', len(data), DATA_RVA, data_raw, file_off_data, 0xC0000040)
    sec_hdr(2, b'.reloc', len(reloc), RELOC_RVA, reloc_raw, file_off_reloc, 0x42000040)

    out = bytearray()
    out += hdr
    out += code + b'\0' * (text_raw - len(code))
    out += data + b'\0' * (data_raw - len(data))
    out += reloc + b'\0' * (reloc_raw - len(reloc))

    meta = {
        'code_len': len(code), 'data_len': len(data),
        'text_raw': text_raw, 'data_raw': data_raw,
        'entry': TEXT_RVA, 'data_rva': DATA_RVA, 'reloc_rva': RELOC_RVA,
        'labels': a.labels, 'data_offsets': offs,
    }
    return bytes(out), meta


def main():
    outp = sys.argv[1]
    blob, meta = build()
    with open(outp, 'wb') as f:
        f.write(blob)
    print('wrote', outp, len(blob), 'bytes')
    print('code', meta['code_len'], 'data', meta['data_len'])
    print('labels', meta['labels'])
    print('data_offsets', meta['data_offsets'])


if __name__ == '__main__':
    main()
