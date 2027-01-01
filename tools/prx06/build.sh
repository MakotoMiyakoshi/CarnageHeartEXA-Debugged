#!/bin/sh
set -eu
sdk=$(psp-config --pspsdk-path)
export SOURCE_DATE_EPOCH=1704067200
echo '4cbc93d30c28cee2a056d6f52cbce6e66ff9450f1d712ee4f59761b9b4486fad  sha256.c
a946e621775fd8251624e77d19f25407c4b6074ab780027e5797b77c7acf79b5  sha256.h' | sha256sum -c -
psp-gcc -Os -G0 -fwrapv -Wall -Wextra -Werror -fno-ident -I"$sdk/include" -c elevation.c sha256.c
psp-gcc -G0 -nostdlib -nostartfiles -L"$sdk/lib" -Wl,-q,-T"$sdk/lib/linkfile.prx",-zmax-page-size=128 elevation.o sha256.o "$sdk/lib/prxexports.o" -lpspmodinfo -lpspuser -lc -o elevation.elf
psp-fixup-imports elevation.elf
psp-prxgen elevation.elf elevation.prx
sha256sum elevation.prx
