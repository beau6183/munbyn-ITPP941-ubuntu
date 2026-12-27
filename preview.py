"""Decode captured ITPP941 output, consuming binary payloads by length."""
import re
import sys
from PIL import Image


def pages(data):
    while data:
        match = re.match(rb'(?:[^\r\n]*\r\n)*?BITMAP 0,0,(\d+),(\d+),1,', data)
        if not match:
            raise ValueError("Missing BITMAP")
        stride, height = map(int, match.groups())
        start = match.end()
        end = start + stride*height
        trailer = re.match(rb'\nPRINT 1,[1-9]\d?\r\n', data[end:])
        if not trailer:
            raise ValueError("Invalid payload length or PRINT")
        yield Image.frombytes('1', (stride*8, height), data[start:end])
        data = data[end+trailer.end():]


if __name__ == '__main__':
    for i, image in enumerate(pages(sys.stdin.buffer.read()), 1):
        image.save(f'{sys.argv[1]}-{i}.png')
