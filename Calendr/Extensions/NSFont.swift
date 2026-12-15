//
//  NSFont.swift
//  Calendr
//
//  Created by Paker on 15/12/2026.
//

import AppKit

extension NSFont {

    /// This preserves monospaced digits
    func resized(to newSize: CGFloat) -> NSFont {
        NSFont(descriptor: fontDescriptor, size: newSize) ?? withSize(newSize)
    }
}
