import SwiftUI

@main
struct Meet2BarApp: App {
    @StateObject var cam = Cam()
    var body: some Scene {
        MenuBarExtra("Meet2", systemImage: "camera.aperture") { Panel(cam: cam) }
            .menuBarExtraStyle(.window)
    }
}

struct Panel: View {
    @ObservedObject var cam: Cam
    @State private var showImage = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle().fill(cam.connected ? .green : .red).frame(width: 8, height: 8)
                Text(cam.connected ? "Meet 2 connected" : "Meet 2 not found").font(.headline)
            }
            Divider()
            Toggle("Face AE", isOn: $cam.faceAE)
            Toggle("Face Focus", isOn: $cam.faceFocus)
            Toggle("HDR", isOn: $cam.hdr)
            Picker("Framing", selection: $cam.framing) {
                Text("Off").tag(0); Text("Auto").tag(1)
            }.pickerStyle(.segmented)
            Picker("FOV", selection: $cam.fov) {
                Text("86°").tag(0); Text("78°").tag(1); Text("65°").tag(2)
            }.pickerStyle(.segmented)
            HStack {
                Text("Zoom")
                Slider(value: $cam.zoom, in: 1...2, step: 0.1)
                Text(String(format: "%.1fx", cam.zoom)).monospacedDigit()
            }
            Divider()
            Picker("Background", selection: $cam.bgMode) {
                Text("Off").tag(0); Text("Green").tag(1); Text("Blur").tag(2); Text("Replace").tag(3)
            }.pickerStyle(.segmented)
            if cam.bgMode == 1 {
                Picker("Color", selection: $cam.bgColor) {
                    Text("Blue").tag(0); Text("Green").tag(1); Text("Red").tag(2)
                    Text("Black").tag(3); Text("White").tag(4)
                }.pickerStyle(.segmented)
            } else if cam.bgMode == 2 {
                HStack {
                    Text("Blur")
                    Slider(value: $cam.bgBlur, in: 0...100, step: 1)
                    Text("\(Int(cam.bgBlur))").monospacedDigit().frame(width: 28, alignment: .trailing)
                }
            }
            Divider()
            DisclosureGroup("Image", isExpanded: $showImage) {
                VStack(alignment: .leading, spacing: 8) {
                    row("Brightness", $cam.bright)
                    row("Contrast", $cam.contrast)
                    row("Saturation", $cam.saturation)
                    row("Sharpness", $cam.sharp)
                    Picker("WB", selection: $cam.wb) {
                        Text("Auto").tag(0); Text("Day").tag(1); Text("Fluor").tag(2); Text("Tung").tag(3)
                    }.pickerStyle(.segmented)
                    Picker("Flicker", selection: $cam.antiFlick) {
                        Text("Off").tag(0); Text("50Hz").tag(1); Text("60Hz").tag(2); Text("Auto").tag(3)
                    }.pickerStyle(.segmented)
                    Button("Reset image to camera defaults") { cam.resetImage() }
                }.padding(.top, 6)
            }
            Divider()
            Toggle("Auto-apply on plug-in", isOn: $cam.autoApply)
            HStack {
                Button("Apply saved") { cam.applyAll() }
                Button("Refresh") { cam.refresh() }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            Text(cam.last).font(.caption).foregroundStyle(.secondary)
        }
        .toggleStyle(.switch)
        .padding(14)
        .frame(width: 320)
    }

    private func row(_ title: String, _ v: Binding<Double>) -> some View {
        HStack {
            Text(title).frame(width: 76, alignment: .leading)
            Slider(value: v, in: 0...100, step: 1)
            Text("\(Int(v.wrappedValue))").monospacedDigit().frame(width: 28, alignment: .trailing)
        }
    }
}

final class Cam: ObservableObject {
    static var shared: Cam?
    private let d = UserDefaults.standard
    private let q = DispatchQueue(label: "meet2core") // one USB call at a time
    private var syncing = false
    private var work: [String: DispatchWorkItem] = [:]
    private var imgInit: Bool

    @Published var connected = false
    @Published var last = "starting..."
    @Published var faceAE: Bool    { didSet { apply("faceAE", faceAE) { m2_face_ae($0) } } }
    @Published var faceFocus: Bool { didSet { apply("faceFocus", faceFocus) { m2_face_focus($0) } } }
    @Published var hdr: Bool       { didSet { apply("hdr", hdr) { m2_hdr($0) } } }
    @Published var framing: Int    { didSet { apply("framing", framing) { m2_framing(Int32($0)) } } }
    @Published var fov: Int        { didSet { apply("fov", fov) { m2_fov(Int32($0)) } } }
    @Published var autoApply: Bool { didSet { d.set(autoApply, forKey: "autoApply") } }
    @Published var zoom: Double {
        didSet {
            guard !syncing else { return }
            d.set(zoom, forKey: "zoom")
            let v = Float(zoom)
            debounce("zoom") { m2_zoom(v) }
        }
    }
    @Published var bright: Double     { didSet { img("bright", 0, bright) } }
    @Published var contrast: Double   { didSet { img("contrast", 1, contrast) } }
    @Published var saturation: Double { didSet { img("saturation", 2, saturation) } }
    @Published var sharp: Double      { didSet { img("sharp", 3, sharp) } }
    @Published var wb: Int            { didSet { apply("wb", wb) { m2_wb(Int32($0)) } } }
    @Published var antiFlick: Int     { didSet { apply("antiFlick", antiFlick) { m2_antiflick(Int32($0)) } } }
    @Published var bgMode: Int        { didSet { apply("bgMode", bgMode) { m2_bg(Int32($0)) } } }
    @Published var bgColor: Int       { didSet { apply("bgColor", bgColor) { m2_bg_color(Int32($0)) } } }
    @Published var bgBlur: Double {
        didSet {
            guard !syncing else { return }
            d.set(bgBlur, forKey: "bgBlur")
            let v = Int32(bgBlur.rounded())
            debounce("bgBlur") { m2_bg_blur(v) }
        }
    }

    init() {
        d.register(defaults: ["faceAE": true, "faceFocus": true, "hdr": false,
                              "framing": 0, "fov": 0, "zoom": 1.0, "autoApply": true,
                              "bright": 50.0, "contrast": 50.0, "saturation": 50.0, "sharp": 50.0,
                              "wb": 0, "antiFlick": 1, "imgInit": false,
                              "bgMode": 0, "bgColor": 1, "bgBlur": 50.0])
        faceAE = d.bool(forKey: "faceAE")
        faceFocus = d.bool(forKey: "faceFocus")
        hdr = d.bool(forKey: "hdr")
        framing = d.integer(forKey: "framing")
        fov = d.integer(forKey: "fov")
        zoom = d.double(forKey: "zoom")
        autoApply = d.bool(forKey: "autoApply")
        bright = d.double(forKey: "bright")
        contrast = d.double(forKey: "contrast")
        saturation = d.double(forKey: "saturation")
        sharp = d.double(forKey: "sharp")
        wb = d.integer(forKey: "wb")
        antiFlick = d.integer(forKey: "antiFlick")
        imgInit = d.bool(forKey: "imgInit")
        bgMode = d.integer(forKey: "bgMode")
        bgColor = d.integer(forKey: "bgColor")
        bgBlur = d.double(forKey: "bgBlur")
        Cam.shared = self
        m2_init { c in DispatchQueue.main.async { Cam.shared?.onConn(c) } }
    }

    func onConn(_ c: Bool) {
        connected = c
        guard c else { last = "camera unplugged"; return }
        if !imgInit { readImage() } // first run: take the camera's current look
        autoApply ? applyAll() : refresh()
    }

    private func report(_ key: String, _ r: Int32) {
        last = "\(key): " + (r == 0 ? "ok" : r == -1 ? "no camera" : "failed (\(r))")
    }

    private func apply<T>(_ key: String, _ v: T, _ fn: @escaping (T) -> Int32) {
        guard !syncing else { return }
        d.set(v, forKey: key)
        q.async {
            let r = fn(v)
            DispatchQueue.main.async { self.report(key, r) }
        }
    }

    // sliders: only send once the value settles
    private func debounce(_ key: String, _ fn: @escaping () -> Int32) {
        work[key]?.cancel()
        let w = DispatchWorkItem { [weak self] in
            self?.q.async {
                let r = fn()
                DispatchQueue.main.async { self?.report(key, r) }
            }
        }
        work[key] = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: w)
    }

    private func img(_ key: String, _ which: Int32, _ v: Double) {
        guard !syncing else { return }
        d.set(v, forKey: key)
        let iv = Int32(v.rounded())
        debounce(key) { m2_img_set(which, iv) }
    }

    private func setImageUI(_ vals: [Int32]) { // order: bright, contrast, saturation, sharp
        let keys = ["bright", "contrast", "saturation", "sharp"]
        syncing = true
        for (i, v) in vals.enumerated() where v >= 0 {
            let dv = Double(v)
            switch i {
            case 0: bright = dv
            case 1: contrast = dv
            case 2: saturation = dv
            default: sharp = dv
            }
            d.set(dv, forKey: keys[i])
        }
        syncing = false
    }

    func readImage() {
        q.async {
            let vals = (0..<4).map { m2_img_get(Int32($0)) }
            DispatchQueue.main.async {
                self.setImageUI(vals)
                if vals.contains(where: { $0 >= 0 }) {
                    self.imgInit = true
                    self.d.set(true, forKey: "imgInit")
                }
            }
        }
    }

    func resetImage() {
        last = "resetting image..."
        q.async {
            let defs = (0..<4).map { m2_img_default(Int32($0)) }
            for (i, v) in defs.enumerated() where v >= 0 { _ = m2_img_set(Int32(i), v) }
            _ = m2_wb(0)
            DispatchQueue.main.async {
                self.setImageUI(defs)
                self.syncing = true; self.wb = 0; self.syncing = false
                self.d.set(0, forKey: "wb")
                self.last = "image reset to camera defaults"
            }
        }
    }

    func applyAll() {
        let (ae, ff, h, fr, fv, z) = (faceAE, faceFocus, hdr, framing, fov, Float(zoom))
        let imgs = imgInit ? [bright, contrast, saturation, sharp].map { Int32($0.rounded()) } : []
        let (w, af) = (Int32(wb), Int32(antiFlick))
        let (bm, bc, bb) = (Int32(bgMode), Int32(bgColor), Int32(bgBlur.rounded()))
        last = "applying..."
        q.async {
            _ = m2_face_ae(ae); _ = m2_face_focus(ff); _ = m2_hdr(h)
            _ = m2_framing(Int32(fr)); _ = m2_fov(Int32(fv)); _ = m2_zoom(z)
            for (i, v) in imgs.enumerated() { _ = m2_img_set(Int32(i), v) }
            _ = m2_wb(w); _ = m2_antiflick(af)
            // background takes priority over framing: both drive media mode, so apply it last
            _ = m2_bg(bm)
            if bm == 1 { _ = m2_bg_color(bc) } else if bm == 2 { _ = m2_bg_blur(bb) }
            DispatchQueue.main.async { self.last = "applied saved settings"; self.refresh() }
        }
    }

    func refresh() {
        q.async {
            let ae = m2_get_face_ae(), h = m2_get_hdr()
            let vals = (0..<4).map { m2_img_get(Int32($0)) }
            DispatchQueue.main.async {
                self.syncing = true
                if ae >= 0 { self.faceAE = ae == 1 }
                if h >= 0 { self.hdr = h == 1 }
                self.syncing = false
                self.setImageUI(vals)
            }
        }
    }
}
