#!/bin/sh
set -eu
sed 's/elevation.c sha256.c/verify.c run.S sha256.c/;s/elevation.o/verify.o run.o/;s/elevation\.elf/verify.elf/g;s/elevation\.prx/verify.prx/g' build.sh > lab-build.sh
sh lab-build.sh
