#!/bin/sh
set -eu
sdk=$(psp-config --pspsdk-path)
export SOURCE_DATE_EPOCH=1704067200
psp-gcc -Os -G0 -Wall -Wextra -Werror -fno-ident -I"$sdk/include" -c probe.c -o probe.o
psp-gcc -G0 -nostdlib -nostartfiles -L"$sdk/lib" -Wl,-q,-T"$sdk/lib/linkfile.prx",-zmax-page-size=128 probe.o "$sdk/lib/prxexports.o" -lpspmodinfo -lpspuser -o probe.elf
psp-fixup-imports probe.elf
psp-prxgen probe.elf probe.prx
sha256sum probe.prx
