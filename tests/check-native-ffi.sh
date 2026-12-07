#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
case "$(uname -s)" in
  Linux) lib="$scratch/libbookffi.so"; cc -std=c99 -Wall -Wextra -Werror -fPIC -shared "$here/ffi-native.c" -o "$lib" ;;
  Darwin) lib="$scratch/libbookffi.dylib"; cc -std=c99 -Wall -Wextra -Werror -dynamiclib "$here/ffi-native.c" -o "$lib" ;;
  *) echo "Native FFI lab requires Linux or macOS and cc" >&2; exit 2 ;;
esac
BOOK_FFI_LIBRARY="$lib" raco test "$here/ffi-native-test.rkt"
