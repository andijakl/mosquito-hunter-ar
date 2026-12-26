#!/usr/bin/env python3
"""Loads only web_nothreads_release.zip out of the 1.3 GB Godot template archive (HTTP range requests)."""
import io
import os
import sys
import urllib.request
import zipfile


class HttpFile(io.RawIOBase):
    def __init__(self, url):
        with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as r:
            self.url, self.size, self.pos = r.url, int(r.headers["Content-Length"]), 0

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, offset, whence=0):
        self.pos = offset + (0, self.pos, self.size)[whence]
        return self.pos

    def readinto(self, buffer):
        if self.pos >= self.size:
            return 0
        end = min(self.pos + len(buffer), self.size) - 1
        request = urllib.request.Request(self.url, headers={"Range": "bytes=%d-%d" % (self.pos, end)})
        with urllib.request.urlopen(request) as r:
            data = r.read()
        buffer[:len(data)] = data
        self.pos += len(data)
        return len(data)


url, target = sys.argv[1:3]
with zipfile.ZipFile(io.BufferedReader(HttpFile(url), 1 << 20)) as archive:
    data = archive.read("templates/web_nothreads_release.zip")
with open(target + ".part", "wb") as f:
    f.write(data)
os.replace(target + ".part", target)
