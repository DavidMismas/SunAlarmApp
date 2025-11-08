//
//  SunCalculator.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 6. 11. 25.
//

import Foundation
import CoreLocation

struct SunCalculator {
    static func sunrise(for date: Date, latitude: Double, longitude: Double, timeZone: TimeZone) -> Date? {
        return calcSunEvent(for: date, latitude: latitude, longitude: longitude, timeZone: timeZone, isSunrise: true)
    }
    
    static func sunset(for date: Date, latitude: Double, longitude: Double, timeZone: TimeZone) -> Date? {
        return calcSunEvent(for: date, latitude: latitude, longitude: longitude, timeZone: timeZone, isSunrise: false)
    }
    
    private static func calcSunEvent(for date: Date, latitude: Double, longitude: Double, timeZone: TimeZone, isSunrise: Bool) -> Date? {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let lngHour = longitude / 15.0
        let t = Double(dayOfYear) + ((isSunrise ? 6 : 18) - lngHour) / 24.0
        
        let M = (0.9856 * t) - 3.289
        var L = M + (1.916 * sin(M * .pi/180)) + (0.020 * sin(2 * M * .pi/180)) + 282.634
        L = normalize(L)
        
        var RA = atan(0.91764 * tan(L * .pi/180)) * 180 / .pi
        RA = normalize(RA)
        
        let Lquadrant  = floor(L/90) * 90
        let RAquadrant = floor(RA/90) * 90
        RA = RA + (Lquadrant - RAquadrant)
        RA /= 15
        
        let sinDec = 0.39782 * sin(L * .pi/180)
        let cosDec = cos(asin(sinDec))
        
        let cosH = (cos(90.833 * .pi/180) - (sinDec * sin(latitude * .pi/180))) / (cosDec * cos(latitude * .pi/180))
        if cosH > 1 || cosH < -1 { return nil } // no sunrise/sunset
        
        var H = isSunrise ? (360 - acos(cosH) * 180 / .pi) : (acos(cosH) * 180 / .pi)
        H /= 15
        
        let T = H + RA - (0.06571 * t) - 6.622
        var UT = T - lngHour
        UT = normalizeHours(UT)
        
        let localTime = UT + Double(timeZone.secondsFromGMT()) / 3600.0
        let hours = Int(localTime)
        let minutes = Int((localTime - Double(hours)) * 60)
        let seconds = Int((((localTime - Double(hours)) * 60) - Double(minutes)) * 60)
        
        var components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        components.hour = hours
        components.minute = minutes
        components.second = seconds
        
        return Calendar.current.date(from: components)
    }
    
    private static func normalize(_ value: Double) -> Double {
        var v = value
        while v < 0 { v += 360 }
        while v >= 360 { v -= 360 }
        return v
    }
    
    private static func normalizeHours(_ value: Double) -> Double {
        var v = value
        while v < 0 { v += 24 }
        while v >= 24 { v -= 24 }
        return v
    }
}

