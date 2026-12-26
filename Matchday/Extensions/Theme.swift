//
//  Theme.swift
//  MyApp
//
//  Created by Sahil Prasad on 13/12/26.
//

import Foundation
import SwiftUI

enum MatchdayTheme{
    
    //MARK : CORE SURFACES
    static let background = Color(hex:"090A09") //main screen ka sbse dark background
    static let surface = Color(hex:"141614") //cards aur containers ka background
    static let surfaceElevated = Color(hex:"1C1F1C") //buttons sbb k liye
    static let border = Color(hex:"262A26") //cards aur patle border ka color
    
    //App ka main neon lime theme k liye
    static let lime = Color(hex: "CCF92B")             // Main highlight / neon lime color
    static let limeMuted = Color(hex: "A9D41B")        // Gradient ke liye thoda halka lime color
    static let cardLight = Color(hex: "F2F4F0")        // Light surface color
    static let cardSilver = Color(hex: "E2E5DF")       // Silverish surface color

    // Status & Text (Text aur live indicator ke colors)
    static let textPrimary = Color(hex: "F7F8F6")      // Main white-ish text
    static let textSecondary = Color(hex: "90968E")    // Halka grey secondary text
    static let textDark = Color(hex: "0C0D0C")         // Lime background ke upar dark text
    static let textDarkMuted = Color(hex: "565B54")    // Dark background par muted text
    static let liveRed = Color(hex: "FF3B30")          // LIVE match dikhane ke liye red color
    
}

//MARK: HEX COLOR HELPER
extension Color{
    init(hex:String){
        //1.String se "#" hata kr sirf alphanumeric characters rkhna
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        //2.Hex String to UInt64 m convert krna
        Scanner(string: cleaned).scanHexInt64(&int)
        let r,g,b,a : UInt64
        switch cleaned.count{
        case 6: // basic rgb format k liye
            (a,r,g,b) = (255,int >> 16,int >> 8 & 0xFF,int & 0xFF)
        case 8: //opacity k saath wala
            (a,r,g,b) = (int >> 24,int >> 16 & 0xFF,int >> 8 & 0xFF,int & 0xFF)
        default: //galat hex h to black fallback
            (a,r,g,b) = (255,0,0,0)
        }
        
        //3. 0-255 values ko 0.0-1.0 range m divide krke SwiftUI Color bnana h
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

//MARK: CUSTOM TICKET SHAPE
struct TicketShape: Shape{
    
    var cornerRadius:CGFloat = 24
    var notchRadius:CGFloat = 12 // side wala cut(better name?)
    var notchPosition:CGFloat = 0.55
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        //1.Corner radius ka min and max size align krna so that overflow na ho
        let r = min(cornerRadius,min(rect.width,rect.height)/4)
        let nr = notchRadius
        let notchY = rect.height * notchPosition
        // Top-left corner se shuru karke top-right tak line aur gol kona
        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
                )

        // Right side par neeche aana aur andar ki taraf semi-circle notch banana
        path.addLine(to: CGPoint(x: rect.maxX, y: notchY - nr))
        path.addArc(
            center: CGPoint(x: rect.maxX, y: notchY),
            radius: nr,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: true
        )

        // Right side se bottom-right corner tak
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        // Bottom edge se bottom-left corner tak
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )

        // Left side par upar jaana aur left side ka notch banana
        path.addLine(to: CGPoint(x: rect.minX, y: notchY + nr))
        path.addArc(
            center: CGPoint(x: rect.minX, y: notchY),
            radius: nr,
            startAngle: .degrees(90),
            endAngle: .degrees(270),
            clockwise: true
        )

        // Left side se wapas top-left corner par band karna
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}
