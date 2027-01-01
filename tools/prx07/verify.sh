#!/bin/sh
set -eu
sed 's/combined.c sha256.c/verify.c run.S sha256.c/;s/combined.o/verify.o run.o/;s/combined\.elf/verify.elf/g;s/combined\.prx/verify.prx/g' build.sh > lab-build.sh
sh lab-build.sh
