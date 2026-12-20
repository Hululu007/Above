#include "above_zip.h"

#include <string.h>
#include <zlib.h>

int above_inflate_raw(const uint8_t *src, size_t src_len, uint8_t *dst, size_t dst_len) {
    if (src == NULL || dst == NULL) { return -1; }
    if (src_len > (size_t)UINT32_MAX || dst_len > (size_t)UINT32_MAX) { return -1; }

    z_stream stream;
    memset(&stream, 0, sizeof(stream));
    if (inflateInit2(&stream, -15) != Z_OK) { return -1; }

    stream.next_in = (Bytef *)src;
    stream.avail_in = (uInt)src_len;
    stream.next_out = (Bytef *)dst;
    stream.avail_out = (uInt)dst_len;

    int status = inflate(&stream, Z_FINISH);
    int written = (int)(dst_len - stream.avail_out);
    inflateEnd(&stream);

    if (status != Z_STREAM_END) { return -1; }
    return written;
}
