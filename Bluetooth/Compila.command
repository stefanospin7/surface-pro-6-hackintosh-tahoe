#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
xcrun clang -arch x86_64 -fobjc-arc -O2 -framework Foundation -framework IOUSBHost -framework IOKit prefer.m -o prefer-build
echo "Compilato prefer-build. Per usarlo esegui bash Installa.command --build"
