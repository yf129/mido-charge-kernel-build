#!/bin/sh
set -eu

apk add --no-cache \
  bash bison flex bc perl make patch \
  clang lld llvm llvm-dev \
  openssl openssl-dev elfutils-dev pahole bpftool \
  binutils gcc musl-dev libgcc curl tar gzip xz git

export PATH=/usr/lib/llvm23/bin:$PATH
clang --version
ld.lld --version
pahole --version
cat /etc/alpine-release

cd /work
curl -fL --retry 5 -o linux.tar.gz \
  https://github.com/msm8953-mainline/linux/archive/refs/tags/v7.1.3-r0.tar.gz
echo "28b3382958229d4efb119ba57bf5bcb8d8b2f0f32558ef6295d9f03b98dc4faf  linux.tar.gz" | sha256sum -c -
tar xzf linux.tar.gz
mv linux-7.1.3-r0 src

cd src
patch -p1 --dry-run < ../charge.patch
patch -p1 < ../charge.patch
grep -c CHARGE_BEHAVIOUR drivers/power/supply/qcom-smbchg.c

cp ../config .config
unset LDFLAGS
make ARCH=arm64 LLVM=1 KBUILD_BUILD_VERSION=3-postmarketos-qcom-msm8953 -j"$(nproc)" Image

grep -a -m1 'Linux version' arch/arm64/boot/Image || true
gzip -9 -n -c arch/arm64/boot/Image > ../vmlinuz.custom
ls -lh ../vmlinuz.custom
gzip -t ../vmlinuz.custom
sha256sum ../vmlinuz.custom
