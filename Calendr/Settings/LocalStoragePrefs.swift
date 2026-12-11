//
//  LocalStoragePrefs.swift
//  Calendr
//
//  Created by Paker on 30/09/22.
//

import Foundation

enum Prefs {
    // Menu Bar
    static let launchAgentEnabled = "launch_agent_enabled"
    static let disabledCalendars = "disabled_calendars"
    static let silencedCalendars = "silenced_calendars"
    static let holidayCalendars = "holiday_calendars"
    static let statusItemIconEnabled = "status_item_icon_enabled"
    static let statusItemIconStyle = "status_item_icon_style"
    static let statusItemDateEnabled = "status_item_date_enabled"
    static let statusItemDateStyle = "status_item_date_style"
    static let statusItemDateFormat = "status_item_date_format"
    static let statusItemLunarDateEnabled = "status_item_lunar_date_enabled"
    static let statusItemBackgroundStyle = "status_item_background_style"
    static let legacyStatusItemBackgroundEnabled = "status_item_background_enabled"
    static let statusItemTextScaling = "status_item_text_scaling"
    static let statusItemOpenOnHover = "status_item_open_on_hover"

    // Next Event
    static let showEventStatusItem = "show_event_status_item"
    static let showEventStatusItemTitle = "show_event_status_item_title"
    static let hiddenEventStatusItemTitleCalendars = "hidden_event_status_item_title_calendars"
    static let eventStatusItemIgnoreMaybe = "event_status_item_ignore_pending"
    static let eventStatusItemCheckRange = "event_status_item_check_range"
    static let eventStatusItemFlashing = "event_status_item_flashing"
    static let eventStatusItemSound = "event_status_item_sound"
    static let eventStatusItemAttentionStartAt5min = "event_status_item_attention_start_at_5min"
    static let eventStatusItemLength = "event_status_item_length"
    static let eventStatusItemDetectNotch = "event_status_item_detect_notch"
    static let eventStatusItemNotchLength = "event_status_item_notch_length"
    static let eventStatusItemTextScaling = "event_status_item_text_scaling"

    static let showFullScreenEvent = "event_status_item_full_screen"
    static let fullScreenEventAlertRange = "event_status_item_full_screen_range"
    static let fullScreenEventTransparencyLevel = "full_screen_event_transparency_level"

    // Calendar
    static let calendarScaling = "calendar_scaling"
    static let firstWeekday = "first_weekday"
    static let highlightedWeekdays = "highlighted_weekdays"
    static let weekCount = "week_count"
    static let showMonthOutline = "show_month_outline"
    static let showWeekNumbers = "show_week_numbers"
    static let showDeclinedEvents = "show_declined_events"
    static let preserveSelectedDate = "preserve_selected_date"
    static let dateHoverOption = "date_hover_option"
    static let calendarAppViewMode = "calendar_app_view_mode"
    static let defaultCalendarApp = "default_calendar_app"
    static let calendarTextScaling = "calendar_text_scaling"
    static let eventDotsStyle = "event_dots_style"
    static let showChineseLunarCalendar = "show_chinese_lunar_calendar"

    // Event Details
    static let showMap = "show_map"
    static let showMapBlacklistRegex = "show_map_blacklist_regex"
    static let showMapBlacklistItems = "show_map_blacklist_items"

    // Events
    static let showPastEvents = "show_past_events"
    static let showOverdueReminders = "show_overdue_reminders"
    static let showAllDayEvents = "show_all_day_events"
    static let showAllDayDetails = "show_all_day_details"
    static let showRecurrenceIndicator = "show_recurrence_indicator"
    static let forceLocalTimeZone = "force_local_time_zone"
    static let showEventListSummary = "show_event_list_summary"
    static let futureEventsDays = "future_events_days"
    static let naturalLanguageEventInputEnabled = "natural_language_event_input_enabled"
    static let naturalLanguageEventInputLanguage = "natural_language_event_input_language"

    // Appearance
    static let appearanceMode = "appearance_mode"
    static let transparencyLevel = "transparency_level"
    static let textScaling = "text_scaling"

    // Misc
    static let lastCheckedVersion = "last_checked_version"
    static let updatedVersion = "updated_version"
    static let permissionSuppressed = "permission_suppressed"
    static let defaultBrowserPerCalendar = "default_browser_per_calendar"
    static let autoCheckForUpdates = "auto_check_for_updates"

    // Security Scope Bookmarks
    static let legacyAttachmentsBookmark = "attachments_folder_bookmark"
    static let attachmentsBookmarkForEvents = "attachments_folder_bookmark_for_events"
    static let attachmentsBookmarkForReminders = "attachments_folder_bookmark_for_reminders"
    static let installationBookmark = "installation_bookmark"

    // System
    static let statusItemPreferredPosition = "NSStatusItem Preferred Position"
}

func registerDefaultPrefs(
    in localStorage: LocalStorageProvider,
    calendar: Calendar = .current,
    preferredLocalizations: [String] = Localizations.preferredLocalizations
) {
    let eventTitleParserLanguage = EventTitleParserLanguage(preferredLocalizations: preferredLocalizations)

    migrateStatusItemBackgroundStyle(in: localStorage)
    migrateAttachmentsBookmark(in: localStorage)

    localStorage.register(defaults: [
        // Menu Bar
        Prefs.launchAgentEnabled: false,
        Prefs.statusItemIconEnabled: true,
        Prefs.statusItemIconStyle: StatusItemIconStyle.calendar.rawValue,
        Prefs.statusItemDateEnabled: true,
        Prefs.statusItemDateStyle: StatusItemDateStyle.short.rawValue,
        Prefs.statusItemDateFormat: AppConstants.defaultCustomDateFormat,
        Prefs.statusItemLunarDateEnabled: ChineseCalendarSupport.isSupported(preferredLocalizations),
        Prefs.statusItemBackgroundStyle: StatusItemBackgroundStyle.transparent.rawValue,
        Prefs.statusItemTextScaling: 1.2,
        Prefs.statusItemOpenOnHover: false,

        // Next Event
        Prefs.showEventStatusItem: false,
        Prefs.showEventStatusItemTitle: true,
        Prefs.hiddenEventStatusItemTitleCalendars: [],
        Prefs.eventStatusItemIgnoreMaybe: false,
        Prefs.eventStatusItemCheckRange: 6,
        Prefs.eventStatusItemFlashing: false,
        Prefs.eventStatusItemSound: false,
        Prefs.eventStatusItemAttentionStartAt5min: true,
        Prefs.showFullScreenEvent: false,
        Prefs.fullScreenEventAlertRange: 0,
        Prefs.fullScreenEventTransparencyLevel: 2,
        Prefs.eventStatusItemTextScaling: 1.2,
        Prefs.eventStatusItemLength: 18,
        Prefs.eventStatusItemDetectNotch: false,
        Prefs.eventStatusItemNotchLength: 6,

        // Calendar
        Prefs.calendarScaling: 1,
        Prefs.firstWeekday: calendar.firstWeekday,
        Prefs.highlightedWeekdays: [0, 6],
        Prefs.weekCount: 6,
        Prefs.showMonthOutline: true,
        Prefs.showWeekNumbers: false,
        Prefs.showDeclinedEvents: false,
        Prefs.preserveSelectedDate: false,
        Prefs.dateHoverOption: false,
        Prefs.eventDotsStyle: EventDotsStyle.multiple.rawValue,
        Prefs.calendarAppViewMode: CalendarViewMode.month.rawValue,
        Prefs.defaultCalendarApp: CalendarApp.calendar.rawValue,
        Prefs.calendarTextScaling: 1,
        Prefs.showChineseLunarCalendar: ChineseCalendarSupport.isSupported(preferredLocalizations),
        Prefs.holidayCalendars: [],

        // Event Details
        Prefs.showMap: true,
        Prefs.showMapBlacklistItems: [
            "Microsoft Teams",
            "Google Meet",
            "Discord",
            "Slack",
            "Zoom",
        ],

        // Events
        Prefs.showPastEvents: true,
        Prefs.showOverdueReminders: true,
        Prefs.showAllDayEvents: true,
        Prefs.showAllDayDetails: true,
        Prefs.showRecurrenceIndicator: true,
        Prefs.forceLocalTimeZone: false,
        Prefs.showEventListSummary: true,
        Prefs.futureEventsDays: 0,
        Prefs.naturalLanguageEventInputEnabled: eventTitleParserLanguage != .universal,
        Prefs.naturalLanguageEventInputLanguage: eventTitleParserLanguage.rawValue,

        // Appearance
        Prefs.appearanceMode: 0,
        Prefs.transparencyLevel: 2,
        Prefs.textScaling: 1,

        // Misc
        Prefs.defaultBrowserPerCalendar: [:],
        Prefs.autoCheckForUpdates: true
    ])
}

private func migrateStatusItemBackgroundStyle(in localStorage: LocalStorageProvider) {

    guard localStorage.bool(forKey: Prefs.legacyStatusItemBackgroundEnabled) else { return }

    localStorage.statusItemBackgroundStyle = StatusItemBackgroundStyle.opaque.rawValue
    localStorage.removeObject(forKey: Prefs.legacyStatusItemBackgroundEnabled)
}

private func migrateAttachmentsBookmark(in localStorage: LocalStorageProvider) {

    guard let data = localStorage.data(forKey: Prefs.legacyAttachmentsBookmark) else { return }

    localStorage.attachmentsBookmarkForEvents = data
    localStorage.removeObject(forKey: Prefs.legacyAttachmentsBookmark)
}

extension LocalStorageProvider {

    // Menu Bar

    @objc dynamic var launchAgentEnabled: Bool {
        get { bool(forKey: Prefs.launchAgentEnabled) }
        set { set(newValue, forKey: Prefs.launchAgentEnabled) }
    }

    @objc dynamic var disabledCalendars: [String] {
        get { stringArray(forKey: Prefs.disabledCalendars) ?? [] }
        set { set(newValue, forKey: Prefs.disabledCalendars) }
    }

    @objc dynamic var silencedCalendars: [String] {
        get { stringArray(forKey: Prefs.silencedCalendars) ?? [] }
        set { set(newValue, forKey: Prefs.silencedCalendars) }
    }

    @objc dynamic var holidayCalendars: [String] {
        get { stringArray(forKey: Prefs.holidayCalendars) ?? [] }
        set { set(newValue, forKey: Prefs.holidayCalendars) }
    }

    @objc dynamic var statusItemIconEnabled: Bool {
        get { bool(forKey: Prefs.statusItemIconEnabled) }
        set { set(newValue, forKey: Prefs.statusItemIconEnabled) }
    }

    @objc dynamic var statusItemIconStyle: String {
        get { string(forKey: Prefs.statusItemIconStyle) ?? "" }
        set { set(newValue, forKey: Prefs.statusItemIconStyle) }
    }

    @objc dynamic var statusItemDateEnabled: Bool {
        get { bool(forKey: Prefs.statusItemDateEnabled) }
        set { set(newValue, forKey: Prefs.statusItemDateEnabled) }
    }

    @objc dynamic var statusItemDateStyle: UInt {
        get { UInt(integer(forKey: Prefs.statusItemDateStyle)) }
        set { set(newValue, forKey: Prefs.statusItemDateStyle) }
    }

    @objc dynamic var statusItemDateFormat: String {
        get { string(forKey: Prefs.statusItemDateFormat) ?? "" }
        set { set(newValue, forKey: Prefs.statusItemDateFormat) }
    }

    @objc dynamic var statusItemLunarDateEnabled: Bool {
        get { bool(forKey: Prefs.statusItemLunarDateEnabled) }
        set { set(newValue, forKey: Prefs.statusItemLunarDateEnabled) }
    }

    @objc dynamic var statusItemBackgroundStyle: String {
        get { string(forKey: Prefs.statusItemBackgroundStyle) ?? "" }
        set { set(newValue, forKey: Prefs.statusItemBackgroundStyle) }
    }

    @objc dynamic var statusItemTextScaling: Double {
        get { double(forKey: Prefs.statusItemTextScaling) }
        set { set(newValue, forKey: Prefs.statusItemTextScaling) }
    }

    @objc dynamic var statusItemOpenOnHover: Bool {
        get { bool(forKey: Prefs.statusItemOpenOnHover) }
        set { set(newValue, forKey: Prefs.statusItemOpenOnHover) }
    }

    // Next Event

    @objc dynamic var showEventStatusItem: Bool {
        get { bool(forKey: Prefs.showEventStatusItem) }
        set { set(newValue, forKey: Prefs.showEventStatusItem) }
    }

    @objc dynamic var showEventStatusItemTitle: Bool {
        get { bool(forKey: Prefs.showEventStatusItemTitle) }
        set { set(newValue, forKey: Prefs.showEventStatusItemTitle) }
    }

    @objc dynamic var hiddenEventStatusItemTitleCalendars: [String] {
        get { stringArray(forKey: Prefs.hiddenEventStatusItemTitleCalendars) ?? [] }
        set { set(newValue, forKey: Prefs.hiddenEventStatusItemTitleCalendars) }
    }

    @objc dynamic var eventStatusItemIgnoreMaybe: Bool {
        get { bool(forKey: Prefs.eventStatusItemIgnoreMaybe) }
        set { set(newValue, forKey: Prefs.eventStatusItemIgnoreMaybe) }
    }

    @objc dynamic var eventStatusItemCheckRange: Int {
        get { integer(forKey: Prefs.eventStatusItemCheckRange) }
        set { set(newValue, forKey: Prefs.eventStatusItemCheckRange) }
    }

    @objc dynamic var eventStatusItemFlashing: Bool {
        get { bool(forKey: Prefs.eventStatusItemFlashing) }
        set { set(newValue, forKey: Prefs.eventStatusItemFlashing) }
    }

    @objc dynamic var eventStatusItemSound: Bool {
        get { bool(forKey: Prefs.eventStatusItemSound) }
        set { set(newValue, forKey: Prefs.eventStatusItemSound) }
    }

    @objc dynamic var eventStatusItemAttentionStartAt5min: Bool {
        get { bool(forKey: Prefs.eventStatusItemAttentionStartAt5min) }
        set { set(newValue, forKey: Prefs.eventStatusItemAttentionStartAt5min) }
    }

    @objc dynamic var showFullScreenEvent: Bool {
        get { bool(forKey: Prefs.showFullScreenEvent) }
        set { set(newValue, forKey: Prefs.showFullScreenEvent) }
    }

    @objc dynamic var fullScreenEventAlertRange: Int {
        get { integer(forKey: Prefs.fullScreenEventAlertRange) }
        set { set(newValue, forKey: Prefs.fullScreenEventAlertRange) }
    }

    @objc dynamic var fullScreenEventTransparencyLevel: Int {
        get { integer(forKey: Prefs.fullScreenEventTransparencyLevel) }
        set { set(newValue, forKey: Prefs.fullScreenEventTransparencyLevel) }
    }

    @objc dynamic var eventStatusItemTextScaling: Double {
        get { double(forKey: Prefs.eventStatusItemTextScaling) }
        set { set(newValue, forKey: Prefs.eventStatusItemTextScaling) }
    }

    @objc dynamic var eventStatusItemLength: Int {
        get { integer(forKey: Prefs.eventStatusItemLength) }
        set { set(newValue, forKey: Prefs.eventStatusItemLength) }
    }

    @objc dynamic var eventStatusItemDetectNotch: Bool {
        get { bool(forKey: Prefs.eventStatusItemDetectNotch) }
        set { set(newValue, forKey: Prefs.eventStatusItemDetectNotch) }
    }

    @objc dynamic var eventStatusItemNotchLength: Int {
        get { integer(forKey: Prefs.eventStatusItemNotchLength) }
        set { set(newValue, forKey: Prefs.eventStatusItemNotchLength) }
    }

    // Calendar

    @objc dynamic var calendarScaling: Double {
        get { double(forKey: Prefs.calendarScaling) }
        set { set(newValue, forKey: Prefs.calendarScaling) }
    }

    @objc dynamic var firstWeekday: Int {
        get { integer(forKey: Prefs.firstWeekday) }
        set { set(newValue, forKey: Prefs.firstWeekday) }
    }

    @objc dynamic var highlightedWeekdays: [Int] {
        get { array(forKey: Prefs.highlightedWeekdays) as? [Int] ?? []  }
        set { set(newValue, forKey: Prefs.highlightedWeekdays) }
    }

    @objc dynamic var weekCount: Int {
        get { integer(forKey: Prefs.weekCount) }
        set { set(newValue, forKey: Prefs.weekCount) }
    }

    @objc dynamic var showMonthOutline: Bool {
        get { bool(forKey: Prefs.showMonthOutline) }
        set { set(newValue, forKey: Prefs.showMonthOutline) }
    }

    @objc dynamic var showWeekNumbers: Bool {
        get { bool(forKey: Prefs.showWeekNumbers) }
        set { set(newValue, forKey: Prefs.showWeekNumbers) }
    }

    @objc dynamic var showDeclinedEvents: Bool {
        get { bool(forKey: Prefs.showDeclinedEvents) }
        set { set(newValue, forKey: Prefs.showDeclinedEvents) }
    }

    @objc dynamic var preserveSelectedDate: Bool {
        get { bool(forKey: Prefs.preserveSelectedDate) }
        set { set(newValue, forKey: Prefs.preserveSelectedDate) }
    }

    @objc dynamic var dateHoverOption: Bool {
        get { bool(forKey: Prefs.dateHoverOption) }
        set { set(newValue, forKey: Prefs.dateHoverOption) }
    }

    @objc dynamic var eventDotsStyle: String {
        get { string(forKey: Prefs.eventDotsStyle) ?? "" }
        set { set(newValue, forKey: Prefs.eventDotsStyle) }
    }

    @objc dynamic var calendarAppViewMode: String {
        get { string(forKey: Prefs.calendarAppViewMode) ?? "" }
        set { set(newValue, forKey: Prefs.calendarAppViewMode) }
    }

    @objc dynamic var defaultCalendarApp: String {
        get { string(forKey: Prefs.defaultCalendarApp) ?? "" }
        set { set(newValue, forKey: Prefs.defaultCalendarApp) }
    }

    @objc dynamic var calendarTextScaling: Double {
        get { double(forKey: Prefs.calendarTextScaling) }
        set { set(newValue, forKey: Prefs.calendarTextScaling) }
    }

    @objc dynamic var showLunarCalendar: Bool {
        get { bool(forKey: Prefs.showChineseLunarCalendar) }
        set { set(newValue, forKey: Prefs.showChineseLunarCalendar) }
    }

    // Event Details

    @objc dynamic var showMap: Bool {
        get { bool(forKey: Prefs.showMap) }
        set { set(newValue, forKey: Prefs.showMap) }
    }

    @objc dynamic var showMapBlacklistRegex: String? {
        get { string(forKey: Prefs.showMapBlacklistRegex) }
        set { set(newValue, forKey: Prefs.showMapBlacklistRegex) }
    }

    @objc dynamic var showMapBlacklistItems: [String] {
        get { stringArray(forKey: Prefs.showMapBlacklistItems) ?? [] }
        set { set(newValue, forKey: Prefs.showMapBlacklistItems) }
    }

    // Events

    @objc dynamic var showPastEvents: Bool {
        get { bool(forKey: Prefs.showPastEvents) }
        set { set(newValue, forKey: Prefs.showPastEvents) }
    }

    @objc dynamic var showOverdueReminders: Bool {
        get { bool(forKey: Prefs.showOverdueReminders) }
        set { set(newValue, forKey: Prefs.showOverdueReminders) }
    }

    @objc dynamic var showAllDayEvents: Bool {
        get { bool(forKey: Prefs.showAllDayEvents) }
        set { set(newValue, forKey: Prefs.showAllDayEvents) }
    }

    @objc dynamic var showAllDayDetails: Bool {
        get { bool(forKey: Prefs.showAllDayDetails) }
        set { set(newValue, forKey: Prefs.showAllDayDetails) }
    }

    @objc dynamic var showRecurrenceIndicator: Bool {
        get { bool(forKey: Prefs.showRecurrenceIndicator) }
        set { set(newValue, forKey: Prefs.showRecurrenceIndicator) }
    }

    @objc dynamic var forceLocalTimeZone: Bool {
        get { bool(forKey: Prefs.forceLocalTimeZone) }
        set { set(newValue, forKey: Prefs.forceLocalTimeZone) }
    }

    @objc dynamic var showEventListSummary: Bool {
        get { bool(forKey: Prefs.showEventListSummary) }
        set { set(newValue, forKey: Prefs.showEventListSummary) }
    }

    @objc dynamic var futureEventsDays: Int {
        get { integer(forKey: Prefs.futureEventsDays) }
        set { set(newValue, forKey: Prefs.futureEventsDays) }
    }

    @objc dynamic var naturalLanguageEventInputEnabled: Bool {
        get { bool(forKey: Prefs.naturalLanguageEventInputEnabled) }
        set { set(newValue, forKey: Prefs.naturalLanguageEventInputEnabled) }
    }

    @objc dynamic var naturalLanguageEventInputLanguage: String {
        get { string(forKey: Prefs.naturalLanguageEventInputLanguage) ?? "" }
        set { set(newValue, forKey: Prefs.naturalLanguageEventInputLanguage) }
    }

    // Appearance

    @objc dynamic var appearanceMode: Int {
        get { integer(forKey: Prefs.appearanceMode) }
        set { set(newValue, forKey: Prefs.appearanceMode) }
    }

    @objc dynamic var transparencyLevel: Int {
        get { integer(forKey: Prefs.transparencyLevel) }
        set { set(newValue, forKey: Prefs.transparencyLevel) }
    }

    @objc dynamic var textScaling: Double {
        get { double(forKey: Prefs.textScaling) }
        set { set(newValue, forKey: Prefs.textScaling) }
    }

    // Misc

    @objc dynamic var lastCheckedVersion: String? {
        get { string(forKey: Prefs.lastCheckedVersion) }
        set { set(newValue, forKey: Prefs.lastCheckedVersion) }
    }

    @objc dynamic var updatedVersion: String? {
        get { string(forKey: Prefs.updatedVersion) }
        set { set(newValue, forKey: Prefs.updatedVersion) }
    }

    @objc dynamic var permissionSuppressed: [String] {
        get { stringArray(forKey: Prefs.permissionSuppressed) ?? [] }
        set { set(newValue, forKey: Prefs.permissionSuppressed) }
    }

    @objc dynamic var defaultBrowserPerCalendar: [String: String] {
        get { dictionary(forKey: Prefs.defaultBrowserPerCalendar) as? [String: String] ?? [:] }
        set { set(newValue, forKey: Prefs.defaultBrowserPerCalendar) }
    }

    @objc dynamic var autoCheckForUpdates: Bool {
        get { bool(forKey: Prefs.autoCheckForUpdates) }
        set { set(newValue, forKey: Prefs.autoCheckForUpdates) }
    }

    // Security Scope Bookmarks
    @objc dynamic var attachmentsBookmarkForEvents: Data? {
        get { data(forKey: Prefs.attachmentsBookmarkForEvents) }
        set { set(newValue, forKey: Prefs.attachmentsBookmarkForEvents) }
    }

    @objc dynamic var attachmentsBookmarkForReminders: Data? {
        get { data(forKey: Prefs.attachmentsBookmarkForReminders) }
        set { set(newValue, forKey: Prefs.attachmentsBookmarkForReminders) }
    }

    @objc dynamic var installationBookmark: Data? {
        get { data(forKey: Prefs.installationBookmark) }
        set { set(newValue, forKey: Prefs.installationBookmark) }
    }
}
