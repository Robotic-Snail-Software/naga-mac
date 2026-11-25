// Read-only: sends only allowlisted GET queries (command id >= 0x80) to 1532:0040.
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/usb/IOUSBLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
static IOReturn xfer(IOUSBDeviceInterface **d, UInt8 type, UInt8 req, UInt8 *buf){
  IOUSBDevRequest r={.bmRequestType=type,.bRequest=req,.wValue=0x0300,.wIndex=0,.wLength=90,.pData=buf};
  return (*d)->DeviceRequest(d,&r);
}
typedef struct {const char*n;UInt8 size,cls,id;UInt8 a[3];} Q;
int main(void){
  CFMutableDictionaryRef m=IOServiceMatching("IOUSBHostDevice"); int v=0x1532,p=0x40;
  CFDictionarySetValue(m,CFSTR("idVendor"),CFNumberCreate(0,kCFNumberIntType,&v));
  CFDictionarySetValue(m,CFSTR("idProduct"),CFNumberCreate(0,kCFNumberIntType,&p));
  io_service_t s=IOServiceGetMatchingService(kIOMainPortDefault,m); if(!s){puts("no device");return 1;}
  IOCFPlugInInterface **pl=0; SInt32 sc; IOReturn k=IOCreatePlugInInterfaceForService(s,kIOUSBDeviceUserClientTypeID,kIOCFPlugInInterfaceID,&pl,&sc);
  if(k||!pl){printf("plugin %x\n",k);return 1;}
  IOUSBDeviceInterface **d=0; (*pl)->QueryInterface(pl,CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID),(LPVOID*)&d); if(!d){puts("no if");return 1;}
  Q q[]={{"firmware",2,0,0x81},{"serial",22,0,0x82},{"device mode",2,0,0x84},{"poll rate",1,0,0x85},
   {"dpi (varstore)",7,4,0x85,{1}},{"dpi (nostore)",7,4,0x85,{0}},
   {"led state scroll",3,3,0x80,{1,1}},{"led state logo",3,3,0x80,{1,4}},{"led state backlight",3,3,0x80,{1,5}},
   {"led effect scroll",3,3,0x82,{1,1}},{"led effect logo",3,3,0x82,{1,4}},{"led effect backlight",3,3,0x82,{1,5}},
   {"led bright scroll",3,3,0x83,{1,1}},{"led bright logo",3,3,0x83,{1,4}},{"led bright backlight",3,3,0x83,{1,5}},
   {"led colour backlight",5,3,0x81,{1,5}}};
  UInt8 tids[]={0xff,0x3f};
  for(int t=0;t<2;t++) for(unsigned i=0;i<sizeof q/sizeof*q;i++){
    if(q[i].id<0x80) continue;
    UInt8 b[90]={0}; b[1]=tids[t];b[5]=q[i].size;b[6]=q[i].cls;b[7]=q[i].id;memcpy(b+8,q[i].a,3);
    for(int j=2;j<88;j++) b[88]^=b[j];
    k=xfer(d,0x21,0x09,b); if(k){printf("%02x %-20s SET err %08x\n",tids[t],q[i].n,k);continue;}
    usleep(50000); UInt8 r[90]={0}; k=xfer(d,0xA1,0x01,r);
    if(k){printf("%02x %-20s GET err %08x\n",tids[t],q[i].n,k);continue;}
    UInt8 c=0;for(int j=2;j<88;j++)c^=r[j];
    printf("%02x %-20s st=%02x tid=%02x echo=%02x/%02x sz=%d crc=%s args:",tids[t],q[i].n,r[0],r[1],r[6],r[7],r[5],c==r[88]?"ok":"BAD");
    if(q[i].id==0x82&&q[i].cls==0) printf(" [serial redacted, nonzero=%d]",r[8]!=0); else for(int j=8;j<16;j++)printf(" %02x",r[j]);
    puts(""); usleep(50000);
  }
  (*d)->Release(d); return 0;
}
