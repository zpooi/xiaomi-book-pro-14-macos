# Structure check for ecdump.efi (own read-only PE parser; Python 3, no third-party modules).
# Usage:
#   python -I -X utf8 check_ecdump.py ecdump.efi                (structure checks only)
#   python -I -X utf8 check_ecdump.py ecdump.efi out.s         (also write the .text as a Go BYTE stream)
# The out.s file can be decoded with the Go toolchain as an independent cross-check:
#   go tool asm -I "$(go env GOROOT)/pkg/include" -o out.o out.s
#   go tool objdump -s blob out.o
# Expected result: "ALL STRUCTURE CHECKS OK", 465 bytes of .text, 129 decoded instructions.
import struct
import sys

p = sys.argv[1]
raw = open(p, 'rb').read()
print('file size', len(raw))
assert raw[0:2] == b'MZ'
e_lfanew = struct.unpack_from('<I', raw, 0x3C)[0]
print('e_lfanew', hex(e_lfanew))
assert raw[e_lfanew:e_lfanew + 4] == b'PE\0\0'
coff = e_lfanew + 4
(machine, nsec, ts, symptr, nsym, optsz, chars) = struct.unpack_from('<HHIIIHH', raw, coff)
print('machine %#x nsec %d optsz %#x chars %#x' % (machine, nsec, optsz, chars))
assert machine == 0x8664 and nsec == 3 and optsz == 0xF0 and chars == 0x22
opt = coff + 20
(magic,) = struct.unpack_from('<H', raw, opt)
print('opt magic %#x' % magic)
assert magic == 0x20B
vals = struct.unpack_from('<HBBIIIIIQIIHHHHHHIIIIHHQQQQII', raw, opt)
names = ['Magic', 'MajLink', 'MinLink', 'SizeOfCode', 'SizeOfInitData', 'SizeOfUninitData',
         'EntryPoint', 'BaseOfCode', 'ImageBase', 'SectionAlign', 'FileAlign',
         'MajOS', 'MinOS', 'MajImg', 'MinImg', 'MajSub', 'MinSub',
         'Win32Ver', 'SizeOfImage', 'SizeOfHeaders', 'CheckSum', 'Subsystem',
         'DllChars', 'StackReserve', 'StackCommit', 'HeapReserve', 'HeapCommit',
         'LoaderFlags', 'NumRva']
d = dict(zip(names, vals))
for k in names:
    print('  %-16s %#x' % (k, d[k]))
assert d['Subsystem'] == 10  # EFI_APPLICATION
assert d['EntryPoint'] == 0x1000
assert d['SectionAlign'] == 0x1000 and d['FileAlign'] == 0x200
assert d['SizeOfHeaders'] == 0x200 and d['SizeOfImage'] == 0x4000

dd = opt + 0x70
dirs = []
for i in range(16):
    rva, size = struct.unpack_from('<II', raw, dd + i * 8)
    dirs.append((rva, size))
print('data dirs (non-empty):', [(i, hex(r), hex(s)) for i, (r, s) in enumerate(dirs) if r or s])

sec = opt + optsz
secs = []
for i in range(nsec):
    o = sec + i * 40
    nm = raw[o:o + 8].rstrip(b'\0').decode()
    vsize, va, rsize, rptr, prel, plin, nrel, nlin, sch = struct.unpack_from('<IIIIIIHHI', raw, o + 8)
    secs.append((nm, vsize, va, rsize, rptr, sch))
    print('sec %-6s vsize %#6x va %#6x rsize %#6x rptr %#6x chars %#x' %
          (nm, vsize, va, rsize, rptr, sch))
    assert rptr % 0x200 == 0 and rsize % 0x200 == 0
    assert rptr + rsize <= len(raw), 'raw out of file'
    assert (va % 0x1000) == 0 and va + max(vsize, rsize) <= d['SizeOfImage']
rng = sorted((va, va + ((max(vsize, rsize) + 0xfff) & ~0xfff)) for _, vsize, va, rsize, _, _ in secs)
for a, b in zip(rng, rng[1:]):
    assert a[1] <= b[0], ('overlap', a, b)
t = [s for s in secs if s[0] == '.text'][0]
assert t[2] <= d['EntryPoint'] < t[2] + t[1]
r = [s for s in secs if s[0] == '.reloc'][0]
assert dirs[5][0] == r[2] and dirs[5][1] >= 12
rel = raw[r[4]:r[4] + dirs[5][1]]
page, bsz = struct.unpack_from('<II', rel, 0)
print('reloc block: page %#x blocksize %d entries %s' % (page, bsz, rel[8:bsz].hex()))
assert page == 0 and bsz == 12 and bsz <= dirs[5][1]
dt = [s for s in secs if s[0] == '.data'][0]
data = raw[dt[4]:dt[4] + dt[1]]
print('data strings:')
o = 0
while o + 2 <= len(data):
    e = o
    while e + 2 <= len(data) and data[e:e + 2] != b'\0\0':
        e += 2
    if e > o:
        try:
            print('  @%#x %r' % (o, data[o:e].decode('utf-16le')))
        except UnicodeDecodeError:
            print('  @%#x non-text' % o)
    o = e + 2
    if o > 280:
        break

if len(sys.argv) > 2:
    text = raw[t[4]:t[4] + t[1]]
    lines = ['#include "textflag.h"', 'TEXT ·blob(SB), NOSPLIT, $0-0']
    for b in text:
        lines.append('\tBYTE $0x%02x' % b)
    with open(sys.argv[2], 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print('wrote', sys.argv[2], len(text), 'bytes')
print('ALL STRUCTURE CHECKS OK')
