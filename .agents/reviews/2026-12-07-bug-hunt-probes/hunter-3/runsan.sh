#!/bin/zsh
export R_HOME=/Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources R_SHARE_DIR=/Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources/share R_INCLUDE_DIR=/Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources/include R_DOC_DIR=/Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources/doc DYLD_FALLBACK_LIBRARY_PATH=/Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources/lib
export ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1
DYLD_INSERT_LIBRARIES=/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/clang/17/lib/darwin/libclang_rt.asan_osx_dynamic.dylib exec /Library/Frameworks/R.framework/Versions/4.6-x86_64/Resources/bin/exec/R --no-echo --no-restore --file=$1
