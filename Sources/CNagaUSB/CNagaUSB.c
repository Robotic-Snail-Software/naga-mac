#include "CNagaUSB.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/usb/IOUSBLib.h>
#include <string.h>
#include <unistd.h>

static void match(CFMutableDictionaryRef dictionary, CFStringRef key, int value) {
    CFNumberRef number = CFNumberCreate(NULL, kCFNumberIntType, &value);
    CFDictionarySetValue(dictionary, key, number);
    CFRelease(number);
}

static IOUSBDeviceInterface **copy_device(int32_t *error) {
    CFMutableDictionaryRef matching = IOServiceMatching("IOUSBHostDevice");
    match(matching, CFSTR("idVendor"), 0x1532);
    match(matching, CFSTR("idProduct"), 0x0040);
    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, matching);
    if (!service) { *error = NAGA_NOT_FOUND; return NULL; }
    IOCFPlugInInterface **plugin = NULL;
    SInt32 score;
    *error = IOCreatePlugInInterfaceForService(service, kIOUSBDeviceUserClientTypeID, kIOCFPlugInInterfaceID, &plugin, &score);
    IOObjectRelease(service);
    if (*error || !plugin) { if (!*error) *error = NAGA_NOT_FOUND; return NULL; }
    IOUSBDeviceInterface **device = NULL;
    (*plugin)->QueryInterface(plugin, CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID), (LPVOID *)&device);
    IODestroyPlugInInterface(plugin);
    if (!device) *error = NAGA_NOT_FOUND;
    return device;
}

static IOReturn transfer(IOUSBDeviceInterface **device, UInt8 type, UInt8 request, UInt8 *data) {
    IOUSBDevRequest r = {.bmRequestType = type, .bRequest = request, .wValue = 0x0300, .wIndex = 0,
                         .wLength = NAGA_REPORT_SIZE, .pData = data};
    IOReturn status = (*device)->DeviceRequest(device, &r);
    return status ? status : (r.wLenDone == NAGA_REPORT_SIZE ? kIOReturnSuccess : kIOReturnUnderrun);
}

int32_t naga_exchange(const uint8_t *request, uint8_t *reply) {
    int32_t status = 0;
    IOUSBDeviceInterface **device = copy_device(&status);
    if (!device) return status;
    UInt8 out[NAGA_REPORT_SIZE];
    memcpy(out, request, NAGA_REPORT_SIZE);
    status = transfer(device, 0x21, 0x09, out);
    for (int attempt = 0; status == 0; attempt++) {
        if (attempt == 10) { status = NAGA_NO_REPLY; break; }
        usleep(50000);
        status = transfer(device, 0xA1, 0x01, reply);
        if (status || (reply[0] != 0 && reply[0] != 1)) break;  // 0 new, 1 busy
    }
    (*device)->Release(device);
    return status;
}
