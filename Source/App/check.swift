import Foundation
@main struct Test {
static func main(){
 var a=[UInt8](repeating:0,count:1800)
 for (i,s) in ["Rete È","Seconda","Rete È"].enumerated(){
 let j=i*36
 a[j]=UInt8(s.utf8.count);a[j+1]=i==2 ? 36 : 6;a[j+2]=UInt8(80-10*i);a[j+3]=1
 for (k,v) in s.utf8.enumerated(){a[j+4+k]=v}
 }
 a[108]=255
 let nets=Network.decode(a)
 precondition(nets.count==2 && nets[0].strength==60 && nets[0].name=="Rete È")
 let dual=Network.decode(a,byBand:true).filter{$0.name=="Rete È"}
 precondition(dual.count==2 && dual[0].band=="5 GHz" && dual[1].band=="2,4 GHz")
 print("Network decoding OK")
 guard CommandLine.arguments.contains("--hardware") else { return }
 let r=Radio();print("IOKit",r.start(),r.iface ?? "-",r.status(12) ?? [],r.status(16) ?? [],r.page(0) != nil)
}}
