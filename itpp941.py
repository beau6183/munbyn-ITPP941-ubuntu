#!/usr/bin/python3
"""CUPS Raster v3 to ITPP941, 203 dpi gap stock."""
import struct
import sys
from PIL import Image

MEDIA = {(798, 798): (100, 100), (812, 1218): (102, 153)}


def convert(src, dst, copies=1):
    endian = {b'3SaR': '<', b'RaS3': '>'}.get(src.read(4))
    if not endian or not 1 <= copies <= 99:
        raise ValueError("Expected CUPS raster v3 and 1–99 copies")
    count = 0
    while header := src.read(1796):
        if len(header) != 1796:
            raise ValueError("Truncated page header")
        fields = struct.unpack_from(endian + '42I', header, 256)
        w, h = fields[29:31]
        if ((w, h) not in MEDIA or fields[5:7] != (203, 203)
                or fields[32:38] != (8, 8, w, 0, 0, 0) or fields[41] != 1):
            raise ValueError(f"Unsupported raster {w}x{h}, expected 203 dpi 8-bit W")
        pixels = src.read(w*h)
        if len(pixels) != w*h:
            raise ValueError("Truncated page pixels")
        stride = (w+7)//8
        # White padding prevents a black stripe along the right edge.
        padded = Image.new('L', (stride*8, h), 255)
        padded.paste(Image.frombytes('L', (w, h), pixels))
        bitmap = padded.point(lambda v: 255 if v > 200 else 0, '1')
        x, y = MEDIA[w, h]
        commands = [
            f'SIZE {x} mm,{y} mm', 'REFERENCE 0,0', 'DIRECTION 0,0',
            'SET GAP ON', 'GAP 3 mm,0 mm', 'OFFSET 0 mm', 'DENSITY 6',
            'SPEED 4', 'SETC AUTODOTTED OFF', 'SETC PAUSEKEY ON',
            'SETC WATERMARK OFF', 'CLS', f'BITMAP 0,0,{stride},{h},1,'
        ]
        dst.write('\r\n'.join(commands).encode('ascii'))
        dst.write(bitmap.tobytes())
        dst.write(f'\nPRINT 1,{copies}\r\n'.encode('ascii'))
        count += 1
    if not count:
        raise ValueError("No raster pages")


if __name__ == '__main__':
    try:
        if len(sys.argv) not in (6, 7):
            raise ValueError("Expected job-id user title copies options [file]")
        with (open(sys.argv[6], 'rb') if len(sys.argv) == 7 else sys.stdin.buffer) as stream:
            convert(stream, sys.stdout.buffer, int(sys.argv[4]))
    except (ValueError, OSError) as error:
        sys.exit(f"ERROR: {error}")
