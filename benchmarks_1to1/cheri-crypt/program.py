"""Encode directed tests using the upstream Cheri.scala and cheriEncrypt/Opcodes.scala masks.
Use the same capability setup as 32_sealAndInvoke.S and its unencrypted control.
"""
from pathlib import Path

def cap(fn,d,a,b):
    return fn<<25 | b<<20 | a<<15 | d<<7 | 0x5b

def addi(d,s,n):
    assert -2048<=n<2048
    return (n&4095)<<20 | s<<15 | d<<7 | 0x13

for encrypt in (0,1):
    words=[cap(1,30,0,1), addi(28,0,0)] # read DDC, clear completion marker
    def addr(offset):
        words.extend([0x800002b7, addi(5,5,offset)])
    for reg,offset,size in [(1,512,32),(2,768,64)]:
        addr(offset)
        words.extend([cap(16,reg,30,5),addi(5,0,size*(1+encrypt)),cap(9,reg,reg,5)])
    words.extend([addi(5,0,-3),cap(13,2,2,5)]) # data cannot execute
    for n,fn,src in [(2,15,30),(1,9,29),(128,13,29)]:
        words.extend([addi(5,0,n),cap(fn,29,src,5)])
    if not encrypt:
        words.extend([0xfffff2b7,addi(5,5,-1),cap(13,1,1,5),cap(13,2,2,5)])
    words.extend([cap(3,3,1,29),cap(3,4,2,29)])
    addr((len(words)+4)*4)
    words.extend([cap(15,6,30,5), cap(126,2,3,4)])
    words.extend([0x300002b7, (28<<20)|(5<<15)|0x2023,0x6f]) # write x28 to test peripheral
    words.extend([0]*(128-len(words)))
    words.extend([addi(28,0,90),cap(127,1,6,10),cap(127,31,31,11),cap(127,0,1,12)])
    words.extend([0]*(192-len(words)))
    words.extend([0x22]*16+[0]*16)
    Path(f'case{encrypt}.hex').write_text(''.join(f'{x:08x}\n' for x in words))
