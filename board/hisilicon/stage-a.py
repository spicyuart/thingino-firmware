#!/usr/bin/env python3
"""Build stageA_fit.bin: the stock flash bytes 0xA30000..0xC60000 with the new
FIT written at +0xE000 (flash 0xA3E000). Same method as the OpenIPC port's
regen_stage3.py. Reads the stock flash dump and kernel.fit, writes one file.

usage: stage-a.py <full_flash_16M.bin> <kernel.fit> <stageA_fit.bin>"""
import hashlib
import sys

START, END, FIT_AT = 0xA30000, 0xC60000, 0xE000

dump, fit_path, out = sys.argv[1:4]
stock = open(dump, 'rb').read()
if len(stock) != 0x1000000:
    sys.exit('%s is %d bytes, not a 16 MiB dump' % (dump, len(stock)))
fit = open(fit_path, 'rb').read()
if fit[:4] != bytes.fromhex('d00dfeed'):
    sys.exit('%s is not a FIT (no d00dfeed magic)' % fit_path)
a = bytearray(stock[START:END])
if FIT_AT + len(fit) > len(a):
    sys.exit('FIT is %d bytes, too big for the 0x%X-byte stage' % (len(fit), len(a)))
a[FIT_AT:FIT_AT + len(fit)] = fit
open(out, 'wb').write(a)
print(out, len(a), hashlib.sha256(a).hexdigest())
