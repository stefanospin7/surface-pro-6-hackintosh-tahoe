import AppKit

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let radio=Radio(), menu=NSMenu(), prefs=UserDefaults.standard
    lazy var item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    var nets=[Network](), current:Network?, pending:Network?, secret:String?
    var state="Inizializzazione…",busy="", expires=Date(), lastScan=Date.distantPast
    var nextAuto=Date.distantPast, pause=false, dialog=false, ready=false
    var switching:(Network,String,Bool)?
    var scanNote=""
    var bands=[String:String]()
    func updateRows(_ data:[UInt8]){
        nets=Network.decode(data)
        let grouped=Dictionary(grouping:Network.decode(data,byBand:true),by:{$0.id})
        bands=grouped.mapValues{$0.map{$0.band}.filter{!$0.isEmpty}.sorted().joined(separator:" / ")}
    }
    var saved:[String] {
        get {prefs.stringArray(forKey:"saved") ?? []}
        set {prefs.set(newValue,forKey:"saved")}
    }
    weak var passwordField:NSSecureTextField?
    weak var plainField:NSTextField?
    weak var eyeButton:NSButton?
    @objc func reveal(){
        guard let key=passwordField,let plain=plainField,let eye=eyeButton else{return}
        let show=plain.isHidden
        let source:NSTextField=show ? key:plain
        let target:NSTextField=show ? plain:key
        let selection=source.currentEditor()?.selectedRange
        source.window?.makeFirstResponder(nil)
        target.stringValue=source.stringValue
        source.stringValue=""
        source.isHidden=true
        target.isHidden=false
        eye.image=icon(show ? "eye.slash":"eye")
        eye.toolTip=show ? "Nascondi password":"Mostra password"
        eye.setAccessibilityLabel(eye.toolTip)
        target.window?.makeFirstResponder(target)
        if let range=selection {target.currentEditor()?.selectedRange=range}
    }
    weak var saveBox:NSButton?
    @objc func securityChanged(_ button:NSPopUpButton){
        let locked=button.indexOfSelectedItem==0
        if !locked && plainField?.isHidden==false {reveal()}
        eyeButton?.isEnabled=locked
        passwordField?.isEnabled=locked;saveBox?.isEnabled=locked
        if !locked {passwordField?.stringValue="";saveBox?.state = .off}
    }
    var auto:Bool { !prefs.bool(forKey:"manualOnly") }
    func applicationDidFinishLaunching(_ note:Notification) {
        menu.delegate=self
        item.menu=menu
        tick()
        render()
        let t=Timer(timeInterval:2,repeats:true){ [weak self] _ in self?.tick() }
        RunLoop.main.add(t,forMode:.common)
    }
    func icon(_ name:String)->NSImage? { NSImage(systemSymbolName:name,accessibilityDescription:nil) }
    func status(_ text:String,_ image:String="wifi.slash") {
        let changed=state != text
        state=text
        item.button?.image=icon(image)
        item.button?.toolTip="Surface WiFi · "+text
        if changed && !menu.items.isEmpty {render()}
    }
    func menuWillOpen(_ menu:NSMenu) {
        if ready && busy.isEmpty && radio.status(16)?[3] != 1 && Date().timeIntervalSince(lastScan)>25 {scan()}
        render()
    }
    @discardableResult func line(_ title:String,_ symbol:String?=nil,_ action:Selector?=nil,_ payload:Any?=nil)->NSMenuItem {
        let v=NSMenuItem(title:title,action:action,keyEquivalent:"")
        if let s=symbol {v.image=icon(s)}
        v.target=self;v.representedObject=payload;v.isEnabled=action != nil
        menu.addItem(v);return v
    }
    func render(){
        menu.removeAllItems()
        menu.addItem(NSMenuItem.sectionHeader(title:"Surface WiFi"))
        line(state,current != nil && radio.status(16)?[3]==1 ? "checkmark.circle.fill":nil)
        let linked=radio.status(16)?[3]==1
        if linked {
            if let ip=radio.ip(){line("IPv4  "+ip)}
            if ready && busy.isEmpty {line("Disconnetti","wifi.slash",#selector(disconnect))}
        }
        if ready {
            menu.addItem(.separator())
            let choices=linked ? NSMenu() : menu
            if linked {
                let selector=line("Cambia rete","wifi")
                selector.submenu=choices
                selector.isEnabled=true
            }
            @discardableResult func option(_ title:String,_ symbol:String?,_ action:Selector?,_ value:Any?=nil)->NSMenuItem {
                let entry=NSMenuItem(title:title,action:action,keyEquivalent:"")
                entry.target=self
                entry.representedObject=value
                if let symbol=symbol {entry.image=icon(symbol)}
                choices.addItem(entry)
                return entry
            }
            option(busy=="scan" ? "Ricerca in corso…" : "Aggiorna reti","arrow.clockwise",busy.isEmpty ? #selector(rescan):nil)
            if !scanNote.isEmpty {option(scanNote,nil,nil)}
            if !nets.isEmpty {choices.addItem(NSMenuItem.sectionHeader(title:"Reti disponibili"))}
            var rows=nets
            if linked,let c=current {
                let active=c
                rows.removeAll{$0.id==c.id}
                rows.insert(active,at:0)
            }
            for n in rows {
                let power=n.strength>0 ? "−\(n.strength) dBm" : "Segnale n.d."
                let image=n.strength==0 ? "wifi" : n.strength<56 ? "wifi" : n.strength<72 ? "wifi" : "wifi.exclamationmark"
                let active=linked && current?.id==n.id
                let v=option(n.display+"    "+(bands[n.id] ?? n.band)+"   "+power,n.locked ? "lock.fill":image,busy.isEmpty && !active ? #selector(choose(_:)):nil,n)
                if active {v.state = .on;v.title=n.display+"    · Connessa"+n.details;v.image=icon("wifi")}
                v.toolTip=(n.channel==0 ? "" : "Canale \(n.channel) · ")+(n.locked ? "Protetta":"Aperta")+(saved.contains(n.id) ? " · Salvata":"")
            }
            option("Altra rete…","plus",busy.isEmpty ? #selector(other):nil)
        }
        menu.addItem(.separator())
        line("Riconnessione automatica",nil,#selector(toggle)).state=auto ? .on:.off
        if !saved.isEmpty {
            let v=line("Dimentica rete","key")
            let sub=NSMenu()
            for id in saved {
                guard let name=decodeName(id) else {continue}
                let entry=NSMenuItem(title:name,action:#selector(forget(_:)),keyEquivalent:"")
                entry.representedObject=id;entry.target=self;sub.addItem(entry)
            }
            v.submenu=sub;v.isEnabled=true
        }
        line("Esci da Surface WiFi","power",#selector(quit))
    }
    func decodeName(_ id:String)->String? {
        guard let d=Data(base64Encoded:String(id.dropLast(5))) else {return nil}
        return String(data:d,encoding:.utf8)
    }
    @objc func quit(){NSApp.terminate(nil)}
    @objc func toggle(){prefs.set(auto,forKey:"manualOnly");pause=false;nextAuto=Date.distantPast}
    @objc func forget(_ sender:NSMenuItem){
        guard let id=sender.representedObject as? String else{return}
        if Vault.remove(id){saved=saved.filter{$0 != id}}else{warn("Il Portachiavi non ha eliminato la password.")}
    }
    @objc func disconnect(){
        pause=true
        if radio.command(17)==0 {begin("stop",15,"Disconnessione…")}
        else {warn("Il driver ha rifiutato la disconnessione.")}
    }
    @objc func rescan(){scan()}
    @objc func other(){ask(nil)}
    @objc func choose(_ sender:NSMenuItem){if let n=sender.representedObject as? Network {ask(n)}}
    func warn(_ message:String){
        let a=NSAlert();a.messageText="Surface WiFi";a.informativeText=message
        NSApp.activate(ignoringOtherApps:true);a.runModal()
    }
    func ask(_ n:Network?){
        dialog=true;defer{dialog=false}
        let a=NSAlert()
        a.messageText=n?.display ?? "Altra rete"
        a.informativeText=n?.locked==false ? "Rete aperta. Il traffico Wi-Fi non è cifrato." : "Inserisci i dati della rete. Sono supportate reti aperte e WPA2 Personal."
        if radio.status(16)?[3]==1 {a.informativeText+=" La rete attuale verrà disconnessa alla conferma."}
        a.addButton(withTitle:"Connetti");a.addButton(withTitle:"Annulla")
        let name=NSTextField(string:n?.name ?? "");name.placeholderString="Nome della rete (SSID)"
        let key=NSSecureTextField();key.placeholderString="Password WPA2"
        if let n=n,saved.contains(n.id) {key.stringValue=Vault.read(n.id) ?? ""}
        let remember=NSButton(checkboxWithTitle:"Salva nel Portachiavi",target:nil,action:nil)
        remember.state=key.stringValue.isEmpty ? .off:.on
        let box=NSStackView();box.orientation = .vertical;box.alignment = .leading;box.spacing=10
        let security=NSPopUpButton();security.addItems(withTitles:["WPA2 Personal","Rete aperta"])
        passwordField=key;saveBox=remember;security.target=self;security.action=#selector(securityChanged(_:))
        if n==nil {box.addArrangedSubview(name);box.addArrangedSubview(security)}
        let plain=NSTextField(string:"")
        plain.placeholderString=key.placeholderString
        plain.isHidden=true
        plain.isAutomaticTextCompletionEnabled=false
        let eye=NSButton(image:icon("eye")!,target:self,action:#selector(reveal))
        eye.toolTip="Mostra password";eye.setAccessibilityLabel(eye.toolTip)
        eye.isBordered=false
        plainField=plain;eyeButton=eye
        defer {plain.stringValue="";key.stringValue=""}
        if n?.locked != false {
            let row=NSStackView(views:[key,plain,eye])
            row.orientation = .horizontal
            row.spacing=8
            row.widthAnchor.constraint(equalToConstant:300).isActive=true
            eye.widthAnchor.constraint(equalToConstant:28).isActive=true
            box.addArrangedSubview(row);box.addArrangedSubview(remember)
        }
        for v in [name] where v.superview != nil {v.widthAnchor.constraint(equalToConstant:300).isActive=true}
        if !box.arrangedSubviews.isEmpty {box.frame.size=box.fittingSize;a.accessoryView=box;a.window.initialFirstResponder=n==nil ? name:key}
        NSApp.activate(ignoringOtherApps:true)
        guard a.runModal() == .alertFirstButtonReturn else{return}
        let chosen=n ?? Network(name:name.stringValue,locked:security.indexOfSelectedItem==0,channel:0,strength:0)
        let password=chosen.locked ? (plain.isHidden ? key.stringValue:plain.stringValue):""
        key.stringValue=""
        guard (1...32).contains(chosen.name.utf8.count),!chosen.locked || (8...63).contains(password.utf8.count) else {warn("Il nome richiede da 1 a 32 byte e la password WPA2 da 8 a 63 byte.");return}
        pause=false
        let save=chosen.locked && remember.state == .on
        if radio.status(16)?[3]==1 {
            guard radio.command(17)==0 else {warn("Disconnessione rifiutata dal driver.");return}
            switching=(chosen,password,save)
            begin("stop",15,"Cambio rete…")
        } else {join(chosen,password,save)}
    }
    func join(_ n:Network,_ password:String,_ save:Bool) {
        nextAuto=Date().addingTimeInterval(120)
        guard radio.command(15,n.name,password)==0 else {status("Connessione rifiutata dal driver");return}
        pending=n;secret=save ? password:nil
        begin("join",90,"Connessione a "+n.display+"…")
    }
    func begin(_ mode:String,_ seconds:Double,_ text:String){
        busy=mode;expires=Date().addingTimeInterval(seconds);status(text,"wifi")
    }
    func scan(){
        guard busy.isEmpty else{return}
        scanNote="";lastScan=Date()
        if radio.command(13)==0 {begin("scan",30,"Ricerca reti…")}
        else {scanNote="Scansione non disponibile";render()}
    }
    func tick(){
        guard !dialog else{return}
        guard radio.start(), let core=radio.status(12),core[1]==1,core[2]==0,let link=radio.status(16) else {
            ready=false;status("Marvell non pronta");return
        }
        if !ready {
            guard radio.page(0) != nil else {status("Serve il driver 1.0.2 · Riavvia");return}
            ready=true
            if link[3]==1 {
                var data=[UInt8]()
                for i in 0..<4 {data += radio.page(UInt64(i)) ?? []}
                updateRows(data)
                current=radio.connectedNetwork()
            }
            if link[3]==0 {scan();return}
        }
        if busy=="stop" && link[3]==0 {
            current=nil;busy=""
            if let (net,key,save)=switching {
                switching=nil
                join(net,key,save)
                return
            }
            status("Disconnesso");lastScan=Date.distantPast;return
        }
        if !busy.isEmpty && Date()>expires {
            switching=nil;pending=nil;secret=nil;busy="";status("Tempo scaduto · Riprova");return
        }
        if busy=="stop" {return}
        if busy=="scan" {
            guard let s=radio.status(14),s[0]==2 else{return}
            if s[1] != 0 {busy="";nets=[];scanNote="Scansione fallita";status(scanNote);render();return}
            guard s[2]==2 else{return}
            var data=[UInt8]()
            for i in 0..<4 {
                guard let p=radio.page(UInt64(i)) else {busy="";scanNote="Errore di lettura";status(scanNote);render();return}
                data+=p
            }
            updateRows(data);busy=""
            if nets.isEmpty {scanNote="Nessuna rete rilevata"}
            if link[3]==1 {
                status((current.map{$0.display+$0.details} ?? "Connesso")+(radio.ip()==nil ? " · In attesa di IP":""),"wifi")
                render()
                return
            }
            current=nil
            status(nets.isEmpty ? "Nessuna rete rilevata":"\(nets.count) reti disponibili")
            render()
            if auto && !pause && Date()>=nextAuto {
                nextAuto=Date().addingTimeInterval(60)
                for id in saved {
                    if let n=nets.first(where:{$0.locked && $0.id==id}),let p=Vault.read(id){join(n,p,false);break}
                }
            }
            return
        }
        if link[3]==1 {
            if current==nil && pending==nil {current=radio.connectedNetwork()}
            if let n=pending {
                current=radio.connectedNetwork() ?? Network(name:n.name,locked:n.locked,channel:0,strength:0);pending=nil
                if let p=secret {
                    secret=nil
                    if Vault.save(n,p){saved=[n.id]+saved.filter{$0 != n.id}}
                    else {warn("Connesso, ma la password non è stata salvata.")}
                }
            }
            busy="";status((current.map{$0.display+$0.details} ?? "Connesso")+(radio.ip()==nil ? " · In attesa di IP":""),"wifi")
            return
        }
        if current != nil || state.hasPrefix("Connesso") {current=nil;status("Connessione persa");nextAuto=Date().addingTimeInterval(15)}
        if busy=="join" {
            if link[0]==12 {busy="";pending=nil;secret=nil;status("Connessione fallita · Verifica la rete")}
            return
        }
        if auto && !pause && !saved.isEmpty && Date()>=nextAuto && Date().timeIntervalSince(lastScan)>35 {scan()}
    }
}
let app=NSApplication.shared
let delegate=App()
app.setActivationPolicy(.accessory)
app.delegate=delegate
app.run()
