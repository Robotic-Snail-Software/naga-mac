#pragma once
#include <stdint.h>

enum { NAGA_REPORT_SIZE = 90, NAGA_NOT_FOUND = -1, NAGA_NO_REPLY = -2 };

/// Sends one 90-byte report to the Naga 2014 and waits for its reply.
/// Returns 0, one of the codes above, or an IOReturn. Not thread safe: serialize calls.
int32_t naga_exchange(const uint8_t *request, uint8_t *reply);
