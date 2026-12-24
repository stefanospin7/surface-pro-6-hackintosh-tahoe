import Foundation
import IOKit
import Security

struct Network {
    let name:String, locked:Bool, channel:Int, strength:Int
    var id:String { Data(name.utf8).base64EncodedString() + (locked ? ".WPA2" : ".open") }
    var band:String {channel==0 ? "" : channel>14 ? "5 GHz":"2,4 GHz"}
    var details:String {channel==0 ? "" : " · "+band+" · ch. "+String(channel)}
    var display:String { name.components(separatedBy:.controlCharacters).joined(separator:" ") }
    static func decode(_ data:[UInt8],byBand:Bool=false) -> [Network] {
        var unique = [String:Network]()
        for i in stride(from:0,to:data.count,by:36) where i+36 <= data.count {
            let count=Int(data[i])
            guard (1...32).contains(count), let name=String(bytes:data[(i+4)..<(i+4+count)],encoding:.utf8) else { continue }
            let n=Network(name:name,locked:data[i+3] != 0,channel:Int(data[i+1]),strength:Int(data[i+2]))
            let group=n.id+(byBand ? n.band:"")
            if let old=unique[group],old.strength>0 && (n.strength==0 || old.strength<=n.strength) {continue}
            unique[group]=n
        }
        return unique.values.sorted { ($0.strength==0 ? 255:$0.strength,$0.name)<($1.strength==0 ? 255:$1.strength,$1.name) }
    }
}

final class Radio {
    func connectedNetwork() -> Network? {
        guard let row=page(4) else {return nil}
        return Network.decode(row).first
    }
    var port:io_connect_t=0
    var service:io_service_t=0
    var iface:String? {
        guard service != 0 else {return nil}
        return IORegistryEntrySearchCFProperty(service,kIOServicePlane,"BSD Name" as CFString,nil,IOOptionBits(kIORegistryIterateRecursively)) as? String
    }
    func start() -> Bool {
        if port != 0 {return true}
        service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("MarvellW8897Controller"))
        guard service != 0 else {return false}
        if IOServiceOpen(service,mach_task_self_,0,&port) != 0 {
            IOObjectRelease(service); service=0; return false
        }
        return true
    }
    deinit {if port != 0 {IOServiceClose(port)};if service != 0 {IOObjectRelease(service)}}
    func status(_ index:UInt32) -> [UInt64]? {
        var count:UInt32=index==12 ? 6:4
        var a=[UInt64](repeating:0,count:Int(count))
        guard port != 0,IOConnectCallScalarMethod(port,index,nil,0,&a,&count)==0,Int(count)==a.count else {return nil}
        return a
    }
    func page(_ n:UInt64) -> [UInt8]? {
        var x=n, b=[UInt8](repeating:0,count:1800),size=1800
        let code=b.withUnsafeMutableBytes { IOConnectCallMethod(port,18,&x,1,nil,0,nil,nil,$0.baseAddress,&size) }
        return code==0 && size==1800 ? b:nil
    }
    func command(_ index:UInt32, _ name:String="", _ password:String="") -> kern_return_t {
        if index==17 {return IOConnectCallScalarMethod(port,17,nil,0,nil,nil)}
        var a=[UInt8](repeating:0,count:index==13 ? 36:104)
        if index==15 {
            guard (1...32).contains(name.utf8.count),password.isEmpty || (8...63).contains(password.utf8.count) else {return kIOReturnBadArgument}
            a[0]=UInt8(name.utf8.count);a[4]=UInt8(password.utf8.count)
            for (i,c) in name.utf8.enumerated(){a[8+i]=c}
            for (i,c) in password.utf8.enumerated(){a[40+i]=c}
        }
        defer { a.withUnsafeMutableBytes { raw in if let p=raw.baseAddress {_ = memset_s(p,raw.count,0,raw.count)} } }
        return a.withUnsafeBytes {IOConnectCallStructMethod(port,index,$0.baseAddress,$0.count,nil,nil)}
    }
    func ip() -> String? {
        guard let dev=iface else {return nil}
        var head:UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head)==0,let first=head else {return nil}
        defer {freeifaddrs(head)}
        var p:UnsafeMutablePointer<ifaddrs>?=first
        while let a=p?.pointee {
            p=a.ifa_next
            guard String(cString:a.ifa_name)==dev,let addr=a.ifa_addr,Int32(addr.pointee.sa_family)==AF_INET else {continue}
            var buf=[CChar](repeating:0,count:128)
            if getnameinfo(addr,socklen_t(addr.pointee.sa_len),&buf,128,nil,0,NI_NUMERICHOST)==0 {
                let v=String(cString:buf);if !v.hasPrefix("169.254.") {return v}
            }
        }
        return nil
    }
}
enum Vault {
    static func query(_ id:String)->[String:Any] {
        [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"local.surface.wifi",kSecAttrAccount as String:id]
    }
    static func read(_ id:String)->String? {
        var q=query(id),result:CFTypeRef?
        q[kSecReturnData as String]=true
        guard SecItemCopyMatching(q as CFDictionary,&result)==errSecSuccess,let d=result as? Data else{return nil}
        return String(data:d,encoding:.utf8)
    }
    static func save(_ n:Network,_ password:String)->Bool {
        var q=query(n.id)
        let attrs=[kSecValueData as String:Data(password.utf8),kSecAttrLabel as String:"Surface WiFi · "+n.display] as [String:Any]
        let code=SecItemUpdate(q as CFDictionary,attrs as CFDictionary)
        if code != errSecItemNotFound {return code==errSecSuccess}
        q.merge(attrs){_,v in v}
        return SecItemAdd(q as CFDictionary,nil)==errSecSuccess
    }
    static func remove(_ id:String)->Bool {
        let c=SecItemDelete(query(id) as CFDictionary)
        return c==errSecSuccess || c==errSecItemNotFound
    }
}
