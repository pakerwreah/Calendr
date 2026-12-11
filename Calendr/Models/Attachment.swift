//
//  Attachment.swift
//  Calendr
//
//  Created by Paker on 06/04/25.
//

import Foundation
import EventKit

enum AttachmentType {
    case event
    case reminder
}

/// A wrapper around the private EKAttachment API
struct Attachment: Equatable {
    let url: URL?
    let localURL: URL?
    let fileName: String
    let fileSize: NSNumber?
    let type: AttachmentType
}

extension Attachment {

    var directoryURL: URL {
        let container = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Group Containers")

        return switch type {
            case .event: container.appendingPathComponent("group.com.apple.calendar/Attachments")
            case .reminder: container.appendingPathComponent("group.com.apple.reminders/Container_v1/Files")
        }
    }

    func bookmarkData(using localStorage: LocalStorageProvider) -> Data? {
        switch type {
            case .event: localStorage.attachmentsBookmarkForEvents
            case .reminder: localStorage.attachmentsBookmarkForReminders
        }
    }

    func setBookmarkData(_ data: Data?, using localStorage: LocalStorageProvider) {
        switch type {
            case .event: localStorage.attachmentsBookmarkForEvents = data
            case .reminder: localStorage.attachmentsBookmarkForReminders = data
        }
    }

    init?(fromEvent attachment: Any) {
        guard let attachment = attachment as? NSObject else { return nil }

        do {
            self.type = .event
            self.url = try attachment.safeValue(forKey: "URL")
            self.localURL = try attachment.safeValue(forKey: "localURL")

            guard url != nil || localURL != nil else {
                return nil
            }

            if localURL == nil {
                guard let url, url.scheme?.hasPrefix("http") == true, url.host() != nil else {
                    return nil
                }
            }

            self.fileName = try attachment.safeValue(forKey: "fileName")
            self.fileSize = try attachment.safeValue(forKey: "fileSize")
        } catch {
            print("Could not decode event attachment", error.localizedDescription)
            return nil
        }
    }

    init?(fromReminder attachment: Any) {
        guard let attachment = attachment as? NSObject else { return nil }

        do {
            self.type = .reminder
            self.url = nil
            self.localURL = try attachment.safeValue(forKey: "fileURL")

            guard localURL != nil else {
                return nil
            }

            self.fileName = try attachment.safeValue(forKey: "uti")
            self.fileSize = try attachment.safeValue(forKey: "fileSize")
        } catch {
            print("Could not decode reminder attachment", error.localizedDescription)
            return nil
        }
    }
}

extension EKEvent {

    var attachments: [Attachment] {
        guard let attachments: [Any] = try? safeValue(forKey: "attachments") else {
            return []
        }

        return attachments.compactMap(Attachment.init(fromEvent:))
    }
}
