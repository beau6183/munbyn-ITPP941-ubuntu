import unittest
import struct
from io import BytesIO
from itpp941 import convert
from preview import pages


def raster():
    header = bytearray(1796)
    struct.pack_into('<2I', header, 276, 203, 203)
    struct.pack_into('<13I', header, 372, 798, 798, 0, 8, 8, 798, 0, 0, 0, 8, 0, 0, 1)
    return b'3SaR' + header + bytes([200, 201]) + bytes(798**2-2)


class Driver(unittest.TestCase):
    def test_pages(self):
        data = raster()
        out = BytesIO()
        convert(BytesIO(data + data[4:]), out, 2)
        self.assertEqual(out.getvalue().count(b'PRINT 1,2'), 2)
        a, b = pages(out.getvalue())
        for im in (a, b):
            self.assertEqual(im.tobytes()[:1], b'@')
            self.assertEqual(im.tobytes()[-1:], b'\x03')
        with self.assertRaises(ValueError):
            list(pages(out.getvalue()[:-1]))

    def test_invalid(self):
        data = raster()
        for bad in (b'', data[:4], data[:50], data[:-1], data[:280]+bytes(4)+data[284:]):
            with self.assertRaises(ValueError):
                convert(BytesIO(bad), BytesIO())
        with self.assertRaises(ValueError):
            convert(BytesIO(data), BytesIO(), 0)
