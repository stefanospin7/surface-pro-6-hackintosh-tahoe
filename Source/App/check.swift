import Foundation
@main struct Test {
static func main(){
 var a=[UInt8](repeating:0,count:1800)
 for (i,s) in ["Rete È","Seconda","Rete È"].enumerated(){
 let j=i*36
 a[j]=UInt8(s.utf8.count);a[j+2]=UInt8(80-10*i);a[j+3]=1
 for (k,v) in s.utf8.enumerated(){a[j+4+k]=v}
 }
 a[108]=255
 let nets=Network.decode(a)
 precondition(nets.count==2 && nets[0].strength==60 && nets[0].name=="Rete È")
 let r=Radio();print("IOKit",r.start(),r.iface ?? "-",r.status(12) ?? [],r.status(16) ?? [],r.page(0) != nil)
}}
