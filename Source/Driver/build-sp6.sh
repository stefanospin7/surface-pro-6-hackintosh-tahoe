#!/bin/bash
set -eu
mkdir -p build/sp6
out=build/sp6
flags=(-target x86_64-apple-macos15.4 -O2 -mkernel -fno-builtin -fstack-protector-strong -fno-common -DKERNEL -DKERNEL_PRIVATE -IMacKernelSDK/Headers -Inxp-mwifiex/mlan -Wno-deprecated-declarations -Wno-multichar)
cat > "$out/module.c" <<'END'
#include <mach/mach_types.h>
#include <mach/kmod.h>
extern kmod_start_func_t _start, MarvellW8897_start;
extern kmod_stop_func_t _stop, MarvellW8897_stop;
KMOD_EXPLICIT_DECL(brainworks.driver.MarvellW8897, "1.0.5", _start, _stop)
__private_extern__ kmod_start_func_t *_realmain = MarvellW8897_start;
__private_extern__ kmod_stop_func_t *_antimain = MarvellW8897_stop;
__private_extern__ int _kext_apple_cc = __APPLE_CC__;
END
for f in "$out/module.c" Contents/MacOS/*.c; do clang "${flags[@]}" -c "$f" -o "$out/$(basename "$f").o"; done
for f in Contents/MacOS/*.cpp; do
 o="$out/$(basename "$f").o"
 if [[ "$f" -nt "$o" ]]; then clang++ "${flags[@]}" -std=gnu++17 -nostdinc++ -fno-exceptions -fno-rtti -c "$f" -o "$o"; fi
done
ld -arch x86_64 -kext -platform_version macos 26.5 "$(xcrun --show-sdk-version)" -o "$out/MarvellW8897Kext" "$out"/*.o build/mlan-core/libmlan8897.a "$(xcrun --show-sdk-path)/usr/lib/libkmod.a"
