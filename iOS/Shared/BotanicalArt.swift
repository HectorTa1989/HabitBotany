import SwiftUI
import UIKit
import HabitBotanyCore

enum BotanyPalette {
    static let paper = Color(hex: 0xF4F0E4)
    static let ink = Color(hex: 0x403C2E)
    static let moss = Color(hex: 0x52664B)
    static let muted = Color(hex: 0x827E6C)
    static let gold = Color(hex: 0xC6A363)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: 1)
    }
}

enum GardenLight {
    static func name(hour: Double) -> String {
        switch hour {
        case 6..<10: return "Morning light"
        case 10..<16: return "A little time to grow"
        case 16..<19: return "The golden hour"
        case 19..<22: return "An evening in the garden"
        default: return "Under the quiet moon"
        }
    }
    static func isNight(_ hour: Double) -> Bool { hour >= 19 || hour < 6 }
    static func sky(_ hour: Double, theme: GardenTheme) -> [Color] {
        if hour >= 22 || hour < 6 { return [Color(hex: 0x243D43), Color(hex: 0x5B716A)] }
        if hour >= 19 { return [Color(hex: 0x777589), Color(hex: 0xB3A3A0)] }
        if hour >= 16 { return [Color(hex: 0xE9C48B), Color(hex: 0xF1E3C6)] }
        if theme == .winter { return [Color(hex: 0xBDCCD0), Color(hex: 0xE6EBE4)] }
        if theme == .autumn { return [Color(hex: 0xDFC19F), Color(hex: 0xEEE1C5)] }
        if theme == .spring { return [Color(hex: 0xCAD8B7), Color(hex: 0xF1EAD4)] }
        return [Color(hex: 0xCAD6B9), Color(hex: 0xF2E9D2)]
    }
}

/// The same Bezier renderer backs Canvas, WidgetKit and the 1080-pixel export.
enum BotanicalPainter {
    static func color(_ hex: UInt32, alpha: CGFloat = 1, wilt: Double = 0) -> CGColor {
        var r = CGFloat((hex >> 16) & 255) / 255, g = CGFloat((hex >> 8) & 255) / 255, b = CGFloat(hex & 255) / 255
        let grey = r * 0.3 + g * 0.59 + b * 0.11
        let amount = CGFloat(min(1, wilt)) * 0.30
        r += (grey - r) * amount; g += (grey - g) * amount; b += (grey - b) * amount
        return UIColor(red: r, green: g, blue: b, alpha: alpha).cgColor
    }
    static func ellipse(_ c: CGContext, _ rect: CGRect, _ hex: UInt32, alpha: CGFloat = 1, wilt: Double = 0) {
        c.setFillColor(color(hex, alpha: alpha, wilt: wilt)); c.fillEllipse(in: rect)
    }
    static func stroke(_ c: CGContext, from a: CGPoint, to b: CGPoint, bend: CGFloat = 0, width: CGFloat, hex: UInt32, wilt: Double = 0) {
        c.setStrokeColor(color(hex, wilt: wilt)); c.setLineWidth(width); c.setLineCap(.round)
        c.beginPath(); c.move(to: a)
        c.addCurve(to: b, control1: CGPoint(x: a.x + bend, y: a.y - (a.y - b.y) * 0.45),
                   control2: CGPoint(x: b.x - bend, y: b.y + (a.y - b.y) * 0.25))
        c.strokePath()
    }
    static func leaf(_ c: CGContext, x: CGFloat, y: CGFloat, length: CGFloat, angle: CGFloat, hex: UInt32 = 0x648650, wilt: Double = 0) {
        c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: angle + CGFloat(wilt) * 0.22)
        let p = CGMutablePath(); p.move(to: .zero)
        p.addCurve(to: CGPoint(x: 0, y: -length), control1: CGPoint(x: -length * 0.52, y: -length * 0.35), control2: CGPoint(x: -length * 0.15, y: -length * 0.88))
        p.addCurve(to: .zero, control1: CGPoint(x: length * 0.39, y: -length * 0.82), control2: CGPoint(x: length * 0.43, y: -length * 0.25))
        c.setFillColor(color(hex, wilt: wilt)); c.addPath(p); c.fillPath()
        stroke(c, from: .zero, to: CGPoint(x: 0, y: -length * 0.88), bend: 1, width: 0.65, hex: 0xD4D9A4, wilt: wilt)
        c.restoreGState()
    }
    static func flower(_ c: CGContext, x: CGFloat, y: CGFloat, radius: CGFloat, petals: Int, hex: UInt32, center: UInt32, phase: CGFloat = 0, wilt: Double = 0) {
        c.saveGState(); c.translateBy(x: x, y: y)
        for i in 0..<petals {
            let a = CGFloat(i) * .pi * 2 / CGFloat(petals) + phase
            leaf(c, x: 0, y: 0, length: radius * (1 + 0.06 * sin(CGFloat(i) * 2.3)), angle: a, hex: hex, wilt: wilt)
        }
        ellipse(c, CGRect(x: -radius * 0.28, y: -radius * 0.28, width: radius * 0.56, height: radius * 0.56), center)
        c.restoreGState()
    }
    static func bed(_ c: CGContext, rect: CGRect, theme: GardenTheme, index: Int) {
        c.saveGState()
        c.translateBy(x: rect.midX, y: rect.midY)
        c.scaleBy(x: rect.width / 200, y: rect.height / 90)
        ellipse(c, CGRect(x: -96, y: -35, width: 192, height: 78), 0x35482F, alpha: 0.16)
        let edge: UInt32 = theme == .winter ? 0xCCD5C8 : theme == .autumn ? 0xA4A07A : 0x91A078
        ellipse(c, CGRect(x: -93, y: -41, width: 186, height: 77), edge)
        ellipse(c, CGRect(x: -84, y: -35, width: 168, height: 65), 0x896850)
        ellipse(c, CGRect(x: -80, y: -34, width: 160, height: 57), 0xA07A58)
        for i in 0..<56 {
            let a = CGFloat(i) * 2.39996
            let r = sqrt(CGFloat(i) / 56)
            let x = cos(a + CGFloat(index)) * r * 73
            let y = sin(a + CGFloat(index)) * r * 24 - 5
            ellipse(c, CGRect(x: x, y: y, width: CGFloat(i % 3 + 1), height: 1.3), i % 2 == 0 ? 0xC29B70 : 0x76593F, alpha: 0.6)
        }
        for i in 0..<7 {
            let a = CGFloat(i) * .pi / 3.5
            ellipse(c, CGRect(x: cos(a) * 87 - 3, y: sin(a) * 33 - 5, width: 7, height: 4), 0xD1C4A0)
        }
        c.restoreGState()
    }
    static func plant(_ c: CGContext, rect: CGRect, species: Species, variety: Variety, stage: Double, wilt: Double, time: Double, hour: Double, watered: Bool) {
        c.saveGState()
        c.translateBy(x: rect.midX, y: rect.maxY - rect.height * 0.10)
        let unit = min(rect.width / 190, rect.height / 230)
        let legendaryScale: CGFloat = stage >= 6.99 ? 1.07 : 1
        c.scaleBy(x: unit * legendaryScale, y: unit * legendaryScale)
        if variety == .ghostOrchid { c.setAlpha(0.72) }
        c.rotate(by: CGFloat(sin(time * 1.3) * 0.012 * min(stage, 4) + wilt * 0.035))
        let legendary = stage >= 6.99
        let night = GardenLight.isNight(hour)
        if legendary || (night && watered) || (night && variety == .bioluminescent) {
            c.setShadow(offset: .zero, blur: 18, color: color(variety == .bioluminescent ? 0x8EE7CD : 0xF6DA88, alpha: 0.6))
            ellipse(c, CGRect(x: -54, y: -130, width: 108, height: 130), 0xE9D59A, alpha: 0.065)
        }
        ellipse(c, CGRect(x: -35, y: -4, width: 70, height: 12), 0x423D2B, alpha: 0.14)
        if stage < 0.05 {
            c.rotate(by: -0.4)
            ellipse(c, CGRect(x: -5, y: -9, width: 11, height: 17), 0x785333)
            stroke(c, from: CGPoint(x: -1, y: -6), to: CGPoint(x: 2, y: 3), width: 1, hex: 0xBD9766)
            c.restoreGState(); return
        }
        let growth = CGFloat(min(stage, 6) / 6)
        let height: CGFloat = 28 + 142 * growth
        let leafCount = max(2, Int(stage * 1.6))
        let flowerScale = CGFloat(max(0, min(1, stage - 4)))
        let green: UInt32 = variety == .bioluminescent ? 0x62AE9D : 0x577547
        if variety == .corpseFlower && stage >= 3 {
            leaf(c, x: 0, y: 0, length: height * 0.9, angle: 0, hex: 0x617547, wilt: wilt)
            leaf(c, x: -2, y: -10, length: height * 0.72, angle: -0.48, hex: 0x843F47, wilt: wilt)
            leaf(c, x: 2, y: -10, length: height * 0.72, angle: 0.48, hex: 0xAB6262, wilt: wilt)
            stroke(c, from: CGPoint(x: 0, y: -10), to: CGPoint(x: 0, y: -height), bend: 5, width: 11, hex: 0xD3B76B)
        } else {
            switch species {
            case .sunflower:
                stroke(c, from: .zero, to: CGPoint(x: 3, y: -height), bend: 5, width: 2 + growth * 5, hex: green, wilt: wilt)
                for i in 0..<leafCount {
                    let sign: CGFloat = i % 2 == 0 ? -1 : 1
                    leaf(c, x: 1, y: -CGFloat(i + 1) * height / CGFloat(leafCount + 2), length: (16 + growth * 26) * (1 - CGFloat(i) * 0.03), angle: sign * (0.8 + CGFloat(wilt) * 0.5), wilt: wilt)
                }
                if flowerScale > 0 {
                    flower(c, x: 3, y: -height, radius: (22 + growth * 21) * flowerScale, petals: 17, hex: 0xE8BE4D, center: 0x76513B, phase: 0.1, wilt: wilt)
                    for i in 0..<42 {
                        let a = CGFloat(i) * 2.4, r = sqrt(CGFloat(i)) * 1.5 * flowerScale
                        ellipse(c, CGRect(x: 2 + cos(a) * r, y: -height + sin(a) * r, width: 1.5, height: 1.5), 0xB58A46)
                    }
                }
            case .lotus:
                ellipse(c, CGRect(x: -74 * growth - 10, y: -17, width: 148 * growth + 20, height: 34), 0x83AAA0, alpha: 0.85)
                for i in 0..<max(2, Int(stage)) {
                    ellipse(c, CGRect(x: CGFloat(i % 3 - 1) * 35 - 18, y: -22 + CGFloat(i / 3) * 13, width: 36, height: 15), 0x6C9270, wilt: wilt)
                }
                if stage < 4 { leaf(c, x: 0, y: -8, length: 15 + growth * 30, angle: 0, hex: 0xB3BC86, wilt: wilt) }
                else {
                    for ring in (0..<3).reversed() {
                        for i in -2...2 {
                            leaf(c, x: CGFloat(i) * 4, y: -9 - CGFloat(2 - ring) * 3,
                                 length: 30 + CGFloat(ring) * 9, angle: CGFloat(i) * (0.25 + flowerScale * 0.3),
                                 hex: ring == 0 ? 0xEAD3CA : ring == 1 ? 0xDAACB9 : 0xC98FA4, wilt: wilt)
                        }
                    }
                }
                if legendary {
                    c.setStrokeColor(color(0xE9F3D5, alpha: 0.5)); c.setLineWidth(1)
                    for i in 0..<3 {
                        let r = CGFloat((time * 12 + Double(i * 25)).truncatingRemainder(dividingBy: 80))
                        c.strokeEllipse(in: CGRect(x: -r, y: -r * 0.25 - 5, width: 2 * r, height: r * 0.5))
                    }
                }
            case .bamboo:
                for shoot in 0..<max(1, Int(stage)) {
                    let x = CGFloat(shoot - Int(stage) / 2) * 15
                    let h = height * (0.7 + 0.3 * abs(sin(CGFloat(shoot + 1))))
                    stroke(c, from: CGPoint(x: x, y: 0), to: CGPoint(x: x + 6, y: -h), bend: 2, width: 3 + growth * 3, hex: shoot % 2 == 0 ? 0x718D51 : 0x93A366, wilt: wilt)
                    for node in 1...max(1, Int(stage)) {
                        let y = -h * CGFloat(node) / CGFloat(max(2, Int(stage) + 1))
                        stroke(c, from: CGPoint(x: x - 3, y: y), to: CGPoint(x: x + 6, y: y), width: 1.5, hex: 0xCAD09E)
                        for k in 0..<3 { leaf(c, x: x + 2, y: y, length: 20 + growth * 13, angle: CGFloat(k - 1) * 0.6 + (node % 2 == 0 ? 0.7 : -0.7), hex: green, wilt: wilt) }
                    }
                }
            case .lavender:
                for i in 0..<max(3, Int(stage * 3)) {
                    let a = CGFloat(i) * 2.4
                    let x = sin(a) * 56 * growth
                    let h = (45 + 75 * growth) * (0.7 + 0.3 * abs(cos(a)))
                    stroke(c, from: CGPoint(x: x * 0.15, y: 0), to: CGPoint(x: x, y: -h), bend: 4, width: 1.5, hex: 0x809273, wilt: wilt)
                    leaf(c, x: x * 0.6, y: -h * 0.5, length: 24, angle: a * 0.15, hex: 0x98A18B, wilt: wilt)
                    if stage >= 4 {
                        for bud in 0..<max(1, Int(6 * flowerScale)) {
                            ellipse(c, CGRect(x: x - 4 + sin(CGFloat(bud)) * 2, y: -h - CGFloat(bud) * 4, width: 7, height: 7), bud % 2 == 0 ? 0xA196BE : 0x827498, wilt: wilt)
                        }
                    }
                }
                if legendary {
                    for i in 0..<3 {
                        let x = CGFloat(sin(time + Double(i) * 2) * 63), y = CGFloat(-110 + cos(time * 1.7 + Double(i)) * 27)
                        ellipse(c, CGRect(x: x - 3, y: y - 3, width: 7, height: 5), 0xE3BE5B)
                        ellipse(c, CGRect(x: x, y: y - 6, width: 6, height: 4), 0xF3EFDC, alpha: 0.8)
                    }
                }
            case .orchid:
                for i in 0..<max(2, Int(stage)) { leaf(c, x: 0, y: 0, length: 25 + growth * 36, angle: CGFloat(i - 2) * 0.53, hex: green, wilt: wilt) }
                stroke(c, from: CGPoint(x: -3, y: 0), to: CGPoint(x: -37, y: 7), bend: 12, width: 2, hex: 0xA5A58C)
                for spike in 0..<(legendary ? 2 : 1) {
                    let offset = CGFloat(spike) * -32
                    stroke(c, from: .zero, to: CGPoint(x: 44 + offset, y: -height * 0.77), bend: -80 * growth, width: 2.5, hex: 0x66744D, wilt: wilt)
                    if stage >= 4 {
                        let pink: UInt32 = variety == .ivory || variety == .ghostOrchid || variety == .nightJasmine ? 0xF2E9DA : variety == .violet ? 0xA08BAE : 0xDAABBD
                        let opening: CGFloat = variety == .nightJasmine && !night ? 0.3 : 1
                        for i in 0..<max(1, Int(stage - 2)) {
                            flower(c, x: 8 + CGFloat(i) * 13 + offset, y: -height * 0.9 + CGFloat(i * i) * 3, radius: (9 + flowerScale * 10) * opening, petals: 5, hex: pink, center: 0xC6A45F, phase: 0.25, wilt: wilt)
                        }
                    }
                }
            case .cherry, .moneyTree:
                for braid in 0..<(species == .moneyTree ? 3 : 1) {
                    let hex: UInt32 = variety == .rainbowEucalyptus ? [0xAF857B, 0x7CA98D, 0xC4AF6F][braid] : 0x897351
                    stroke(c, from: CGPoint(x: CGFloat(braid - 1) * 3, y: 0), to: CGPoint(x: CGFloat(braid - 1) * 3, y: -height), bend: CGFloat(braid - 1) * 14, width: 3 + growth * 3, hex: hex)
                }
                for i in 0..<max(2, Int(stage * 2)) {
                    let a = CGFloat(i) * 2.399
                    let x = sin(a) * (22 + growth * 52), y = -height * (0.5 + 0.45 * abs(cos(a)))
                    stroke(c, from: CGPoint(x: 0, y: -height * 0.4), to: CGPoint(x: x, y: y), bend: x * 0.3, width: 1.5, hex: 0x8B7656)
                    if species == .cherry && stage >= 5 {
                        for j in 0..<4 {
                            flower(c, x: x + CGFloat(j % 2) * 12, y: y + CGFloat(j / 2) * 10, radius: 9 + flowerScale * 3, petals: 5, hex: j % 2 == 0 ? 0xEBC5C6 : 0xDDA8B4, center: 0xF7DFB0, wilt: wilt)
                        }
                    } else {
                        for j in 0..<(species == .moneyTree ? 5 : 2) {
                            leaf(c, x: x, y: y, length: 14 + growth * 21, angle: CGFloat(j - 2) * 0.65, hex: i % 2 == 0 ? 0x79935E : green, wilt: wilt)
                        }
                    }
                    if legendary && species == .moneyTree { ellipse(c, CGRect(x: x - 3, y: y - 4, width: 7, height: 8), 0xDCBB64) }
                }
                if legendary && species == .cherry {
                    for i in 0..<9 {
                        let y = CGFloat((time * 18 + Double(i * 19)).truncatingRemainder(dividingBy: 160)) - 160
                        ellipse(c, CGRect(x: CGFloat(sin(time + Double(i)) * 65), y: y, width: 5, height: 3), 0xF1C9CD, alpha: 0.8)
                    }
                }
            case .succulent:
                for rosette in 0..<(stage >= 4 ? 3 : 1) {
                    let x: CGFloat = rosette == 0 ? 0 : rosette == 1 ? -44 : 41
                    let scale: CGFloat = rosette == 0 ? 1 : 0.55
                    for ring in (1...3).reversed() {
                        for i in 0..<8 {
                            leaf(c, x: x, y: -8, length: (14 + growth * 16) * CGFloat(ring) * scale,
                                 angle: CGFloat(i) * .pi / 4 + CGFloat(ring) * 0.3,
                                 hex: variety == .bioluminescent ? 0x79BDB1 : ring % 2 == 0 ? 0x8BA897 : 0x719684, wilt: wilt)
                        }
                    }
                }
                if stage >= 5 {
                    stroke(c, from: .zero, to: CGPoint(x: 8, y: -height), bend: 20, width: 2, hex: 0x91A875)
                    for i in 0..<4 { flower(c, x: 8 + CGFloat(i % 2) * 8, y: -height + CGFloat(i) * 9, radius: 7, petals: 5, hex: 0xE7B69D, center: 0xD7B967) }
                }
            }
        }
        c.restoreGState()
    }
}

struct PlantArt: View, Animatable {
    var species: Species
    var variety: Variety = .classic
    var stage: Double
    var wilt: Double = 0
    var time: Double = 0
    var hour: Double = 12
    var watered = false
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(stage, wilt) }
        set { stage = newValue.first; wilt = newValue.second }
    }
    var body: some View {
        Canvas { context, size in
            context.withCGContext { c in
                BotanicalPainter.plant(c, rect: CGRect(origin: .zero, size: size), species: species,
                    variety: variety, stage: stage, wilt: wilt, time: time, hour: hour, watered: watered)
            }
        }
        .accessibilityHidden(true)
    }
}

struct SoilBed: View {
    var theme: GardenTheme = .botanical
    var index = 0
    var body: some View {
        Canvas { context, size in
            context.withCGContext { BotanicalPainter.bed($0, rect: CGRect(origin: .zero, size: size), theme: theme, index: index) }
        }.accessibilityHidden(true)
    }
}

struct WaterParticles: View {
    var start: Date?
    var time: Date
    var body: some View {
        Canvas { context, size in
            guard let start else { return }
            let age = time.timeIntervalSince(start)
            guard age >= 0 && age < 3 else { return }
            for i in 0..<24 {
                let t = (age * 0.85 - Double(i) * 0.026)
                guard t > 0 && t < 1 else { continue }
                let x = size.width * (0.25 + Double(i % 7) * 0.083) + sin(Double(i * 3)) * 8
                let y = size.height * (0.07 + t * 0.72)
                let r = 2.2 + sin(Double(i))
                context.opacity = (1 - t) * min(1, age * 5)
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r * 2)), with: .color(Color(hex: 0xC8EDF0)))
                if i % 3 == 0 {
                    context.stroke(Path { p in p.move(to: CGPoint(x: x - 3, y: y)); p.addLine(to: CGPoint(x: x + 3, y: y)); p.move(to: CGPoint(x: x, y: y - 3)); p.addLine(to: CGPoint(x: x, y: y + 3)) }, with: .color(.white), lineWidth: 0.8)
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
