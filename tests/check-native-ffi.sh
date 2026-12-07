#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
runtime_arch=$(racket -e '(display (system-type (quote arch)))')
printf 'Racket architecture: %s; host: %s\n' "$runtime_arch" "$(uname -m)"
case "$(uname -s)" in
  Linux)
    lib="$scratch/libbookffi.so"
    cc -std=c99 -Wall -Wextra -Werror -fPIC -shared "$here/ffi-native.c" -o "$lib"
    ;;
  Darwin)
    # The Racket VM can run under Rosetta; uname/cc defaults are not
    # necessarily the architecture of the process loading this library.
    case "$runtime_arch" in
      x86_64) target_arch=x86_64 ;;
      aarch64|arm64) target_arch=arm64 ;;
      *) echo "Unsupported macOS Racket architecture: $runtime_arch" >&2; exit 2 ;;
    esac
    lib="$scratch/libbookffi.dylib"
    cc -arch "$target_arch" -std=c99 -Wall -Wextra -Werror -dynamiclib "$here/ffi-native.c" -o "$lib"
    # -verify_arch consumes the remaining arguments as architecture names.
    lipo "$lib" -verify_arch "$target_arch"
    ;;
  *) echo "Native FFI lab requires Linux or macOS and cc" >&2; exit 2 ;;
esac
BOOK_FFI_LIBRARY="$lib" raco test "$here/ffi-native-test.rkt"
