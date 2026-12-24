#import <Foundation/Foundation.h>
#import <IOUSBHost/IOUSBHost.h>
#include <unistd.h>
#include <signal.h>
static volatile sig_atomic_t done;
static void stop(int s){done=1;}
static io_service_t findUSB(int v,int p,int location){
 NSMutableDictionary *m=CFBridgingRelease(IOServiceMatching("IOUSBHostDevice"));
 m[@"idVendor"]=@(v);m[@"idProduct"]=@(p);
 if(location)m[@"locationID"]=@(location);
 return IOServiceGetMatchingService(kIOMainPortDefault,CFBridgingRetain(m));
}
int main(int argc,char **argv){
 signal(SIGTERM,stop); signal(SIGINT,stop);
 IOUSBHostDevice *held=nil; uint64_t previous=0;
 while(!done) @autoreleasepool {
  io_service_t tp=findUSB(0x2357,0x0604,0), mv=findUSB(0x1286,0x204c,0x14300000);
  uint64_t uid=0;
  if(mv) IORegistryEntryGetRegistryEntryID(mv,&uid);
  if(argc>1){printf("UB500=%d Marvell=%d\n",!!tp,!!mv);return !(tp&&mv);}
  if(held && (!tp || uid!=previous)){[held destroy];held=nil;}
  else if(tp && mv && uid && !held){
   NSError *error=nil;
   held=[[IOUSBHostDevice alloc] initWithIOService:mv options:IOUSBHostObjectInitOptionsDeviceCapture queue:nil error:&error interestHandler:nil];
   previous=uid;
   if(!held){NSLog(@"%@",error);return 1;}
  }
  if(tp)IOObjectRelease(tp);
  if(mv)IOObjectRelease(mv);
  sleep(3);
 }
 [held destroy];return 0;
}
