#!/bin/sh
# stands in for yt-dlp in the tests: makes a 3 second test video at the -o path
while [ $# -gt 0 ]; do [ "$1" = "-o" ] && out="$2"; shift; done
ffmpeg -loglevel error -y -f lavfi -i testsrc=size=320x240:rate=15:duration=3 -f lavfi -i sine=duration=3 -shortest "$(echo "$out" | sed 's/%(ext)s/mp4/')"
