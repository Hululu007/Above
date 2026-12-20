#ifndef ABOVE_ZIP_H
#define ABOVE_ZIP_H

#include <stddef.h>
#include <stdint.h>

/// Inflates one raw DEFLATE stream (a ZIP member, no zlib header).
/// Returns the number of bytes written, or -1 on failure.
int above_inflate_raw(const uint8_t *src, size_t src_len, uint8_t *dst, size_t dst_len);

#endif
