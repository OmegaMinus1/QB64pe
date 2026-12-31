// Lets Assimp and unzip use QB64-PE's miniz in place of zlib
#pragma once

#include "../../../../data/miniz.h"

#ifndef ZEXPORT
#    define ZEXPORT
#endif
#ifndef ZEXTERN
#    define ZEXTERN extern
#endif
#ifndef OF
#    define OF(args) args
#endif
#ifndef z_off64_t
#    define z_off64_t long long
#endif
#ifndef Z_TREES
#    define Z_TREES 6
#endif
#ifndef Z_BINARY
#    define Z_BINARY 0
#endif
#ifndef Z_ASCII
#    define Z_ASCII 1
#endif
#ifndef z_off_t
#    define z_off_t long
#endif

#ifndef inflateSetDictionary
// Only needed for compressed .x files, whose importer isn't included
static inline int inflateSetDictionary(z_stream *stream, const Bytef *dictionary, uInt length) {
    (void)stream;
    (void)dictionary;
    (void)length;
    return Z_STREAM_ERROR;
}
#endif
