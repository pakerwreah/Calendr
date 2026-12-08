//
//  NextEventViewModel.swift
//  Calendr
//
//  Created by Paker on 24/02/2021.
//

import Cocoa
import RxSwift

enum NextEventType {
    case event
    case reminder
}

private extension NextEventType {

    func matches(_ type: EventType) -> Bool {
        switch (self, type) {
        case (.event, .event), (.reminder, .reminder):
            return true
        default:
            return false
        }
    }
}

// prevent growing indefinitely
private let MAX_SKIPPED = 10

private struct Skipped: Equatable {
    let id: String
    let start: Date

    init(_ event: EventModel) {
        id = event.externalId
        start = event.start
    }
}

private struct NextEvent: Equatable {
    let event: EventModel
    let grouped: [EventModel]
    let isInProgress: Bool
    let isInFullscreenRange: Bool
}

class NextEventViewModel {

    let title: Observable<String>
    let isTitleVisible: Observable<Bool>
    let time: Observable<String>
    let barStyle: Observable<EventBarStyle>
    let barColor: Observable<NSColor>
    let backgroundColor: Observable<NSColor>
    let hasEvent: Observable<Bool>
    var isVisible: Observable<Bool> { hasEvent }
    var isPending: Observable<Bool>
    let textScaling: Observable<Double>
    let fullScreenViewModel: Observable<EventFullScreenViewModel?>

    private let disposeBag = DisposeBag()
    private let nextEvent = BehaviorSubject<NextEvent?>(value: nil)
    private let skippedEvents = BehaviorSubject<[Skipped]>(value: [])
    private let actionCallback = PublishSubject<ContextCallbackAction>()

    private let isShowingDetailsModal: BehaviorSubject<Bool>

    private let type: NextEventType
    private let localStorage: LocalStorageProvider
    private let clipboard: ClipboardProviding
    private let settings: NextEventSettings
    private let dateProvider: DateProviding
    private let calendarService: CalendarServiceProviding
    private let geocoder: GeocodeServiceProviding
    private let weatherService: WeatherServiceProviding
    private let workspace: WorkspaceServiceProviding
    private let networkProvider: NetworkServiceProviding
    private let scheduler: SchedulerType

    init(
        type: NextEventType,
        localStorage: LocalStorageProvider,
        clipboard: ClipboardProviding,
        soundPlayer: SoundProviding,
        settings: NextEventSettings,
        nextEventCalendars: Observable<[String]>,
        dateProvider: DateProviding,
        calendarService: CalendarServiceProviding,
        geocoder: GeocodeServiceProviding,
        weatherService: WeatherServiceProviding,
        workspace: WorkspaceServiceProviding,
        networkProvider: NetworkServiceProviding,
        screenProvider: ScreenProviding,
        isShowingDetailsModal: BehaviorSubject<Bool>,
        scheduler: SchedulerType
    ) {

        self.type = type
        self.localStorage = localStorage
        self.clipboard = clipboard
        self.dateProvider = dateProvider
        self.calendarService = calendarService
        self.geocoder = geocoder
        self.weatherService = weatherService
        self.settings = settings
        self.workspace = workspace
        self.networkProvider = networkProvider
        self.isShowingDetailsModal = isShowingDetailsModal
        self.textScaling = settings.eventStatusItemTextScaling
        self.scheduler = scheduler

        let throttledHoursToCheck = settings.eventStatusItemCheckRange
            .throttle(.seconds(1), scheduler: scheduler)

        let fetchedEvents = Observable
            .combineLatest(
                settings.showEventStatusItem,
                throttledHoursToCheck,
                nextEventCalendars
            )
            .repeat(when: calendarService.changeObservable)
            .repeat(when: dateProvider.calendarUpdated.void())
            .flatMapLatest { isEnabled, hoursToCheck, calendars -> Single<[EventModel]> in

                guard isEnabled else { return .just([]) }

                // `calendarUpdated` can take up to 24h to trigger (NSCalendarDayChanged)
                // so we need to fetch ahead to cover the worst case scenario
                let fetchAhead = 24

                var start = dateProvider.calendar.startOfDay(for: dateProvider.now)
                let end = dateProvider.calendar.date(byAdding: .hour, value: hoursToCheck + fetchAhead, to: start)!

                if type == .reminder {
                    start = dateProvider.calendar.date(byAdding: .day, value: -7, to: start)!
                }

                return calendarService.events(from: start, to: end, calendars: calendars)
            }
            .share(replay: 1)

        let filteredEvents = Observable
            .combineLatest(
                fetchedEvents, skippedEvents, settings.eventStatusItemIgnoreMaybe
            )
            .map { events, skipped, ignoreMaybe in
                events.filter { event in
                    type.matches(event.type) &&
                    event.type != .reminder(completed: true) &&
                    !event.isAllDay &&
                    event.status != .declined &&
                    !(ignoreMaybe && event.status == .maybe) &&
                    !skipped.contains(Skipped(event))
                }
            }

        let overdueReminders = Observable
            .combineLatest(
                fetchedEvents, settings.showOverdueReminders
            )
            .map { events, showOverdueReminders -> [EventModel] in

                guard type == .reminder, showOverdueReminders else { return [] }

                return events.filter { event in
                    event.type == .reminder(completed: false) &&
                    dateProvider.calendar.isDate(event.start, lessThan: dateProvider.now, granularity: .day)
                }
            }

        let nextEventTickingObservable = Observable
            .combineLatest(
                filteredEvents,
                overdueReminders,
                settings.eventStatusItemCheckRange,
                settings.fullScreenEventAlertRange
            )
            .distinctUntilChanged(==)
            .flatMapLatest {
                [dateProvider] events,
                overdue,
                hoursToCheck,
                fullScreenRange -> Observable<NextEvent?> in

                Observable<Int>.interval(.seconds(1), scheduler: scheduler)
                    .void()
                    .startWith(())
                    .map {
                        let now = dateProvider.now

                        let eventsInRange = events
                            .filter { event in
                                // event has not ended
                                dateProvider.calendar.isDate(now, lessThan: event.end, granularity: .second)
                                &&
                                // event is in the configured range to check
                                now.distance(to: event.start) <= 3600 * max(0.5, Double(hoursToCheck))
                            }

                        let eligibleEvents = overdue + eventsInRange

                        guard !eligibleEvents.isEmpty else { return nil }

                        let upcoming = Dictionary(grouping: eligibleEvents, by: \.start)
                            .sorted {
                                abs($0.key.distance(to: now))
                            }
                            .first!.value
                            .sorted(by: \.id)

                        let event = if upcoming.count > 1 {
                            makeEventsGroup(type, upcoming, calendarService, workspace)
                        } else {
                            upcoming.first
                        }

                        guard let event else { return nil }

                        let isInProgress = dateProvider.calendar.isDate(
                            now,
                            greaterThanOrEqualTo: event.start,
                            granularity: .second
                        )

                        let isInFullscreenRange = if isInProgress { true }
                        else if fullScreenRange > 0, let start = dateProvider.calendar.date(
                            byAdding: .minute,
                            value: -fullScreenRange,
                            to: event.start
                        ) {
                            dateProvider.calendar.isDate(
                                now,
                                greaterThanOrEqualTo: start,
                                granularity: .minute
                            )
                        }
                        else { false }

                        return NextEvent(
                            event: event,
                            grouped: upcoming,
                            isInProgress: isInProgress,
                            isInFullscreenRange: isInFullscreenRange
                        )
                    }
            }
            .share(replay: 1)

        nextEventTickingObservable
            .distinctUntilChanged()
            .bind(to: nextEvent)
            .disposed(by: disposeBag)

        fullScreenViewModel = Observable
            .combineLatest(
                nextEvent,
                settings.showFullScreenEvent
            )
            .distinctUntilChanged(
                { next, isFullScreenEnabled in
                    (next?.event.externalId, next?.isInFullscreenRange, isFullScreenEnabled)
                },
                comparer: ==
            )
            .flatMapLatest { data in
                Observable.combineLatest(
                    screenProvider.isLockedObservable,
                    settings.isPresented
                )
                .filter { $0 == (false, false) }
                .take(1)
                .map(data)
            }
            .withLatestFrom(settings.forceLocalTimeZone) { ($0.0, $0.1, $1) }
            .map { [actionCallback] next, isFullScreenEnabled, forceLocalTimeZone in

                guard
                    isFullScreenEnabled,
                    let next,
                    next.isInFullscreenRange,
                    let event = next.grouped.first
                else { return nil }

                let isOverdue = dateProvider.calendar.isDate(
                    event.end,
                    lessThan: dateProvider.now,
                    granularity: .day
                )

                guard !isOverdue else { return nil }

                return EventFullScreenViewModel(
                    event: event,
                    dateProvider: dateProvider,
                    forceLocalTimeZone: forceLocalTimeZone,
                    localStorage: localStorage,
                    workspace: workspace,
                    scheduler: scheduler,
                    onSkip: {
                        actionCallback.onNext(
                            .event(event, .skip)
                        )
                    }
                )
            }

        let event = nextEvent.map(\.?.event)

        isPending = event
            .skipNil()
            .map { $0.status == .pending }
            .distinctUntilChanged()

        barColor = event
            .skipNil()
            .map(\.calendar.color)
            .distinctUntilChanged()

        barStyle = event
            .skipNil()
            .map { $0.type ~= .event(.maybe) ? .bordered : .filled }
            .distinctUntilChanged()

        backgroundColor = Observable
            .combineLatest(
                nextEventTickingObservable,
                settings.eventStatusItemFlashing,
                settings.eventStatusItemAttentionStartAt5min
            )
            .map { [dateProvider] nextEvent, flashing, startAt5min in

                guard let nextEvent, nextEvent.event.status != .pending else { return .clear }

                guard !nextEvent.isInProgress else {
                    return nextEvent.event.calendar.color.withAlphaComponent(0.3)
                }

                guard flashing else { return .clear }

                let diff = dateProvider.calendar.dateComponents([.minute, .second], from: dateProvider.now, to: nextEvent.event.start)

                guard let minutes = diff.minute, let seconds = diff.second else { return .clear }

                // flash continuously under 30 seconds to start
                if minutes == 0, seconds <= 30 {
                    return seconds % 2 == 0 ? .systemRed : .clear
                }

                // flash 5x every minute
                if minutes <= 5, startAt5min {
                    return seconds > 50 && seconds % 2 == 1 ? .systemRed : .clear
                }

                return .clear
            }
            .distinctUntilChanged()

        Observable
            .combineLatest(
                nextEventTickingObservable,
                settings.eventStatusItemSound,
                settings.eventStatusItemAttentionStartAt5min
            )
            .compactMap { [dateProvider] nextEvent, soundEnabled, startAt5min -> SystemSound? in

                guard soundEnabled, let nextEvent, !nextEvent.isInProgress, nextEvent.event.status != .pending else { return nil }

                let diff = dateProvider.calendar.dateComponents([.minute, .second], from: dateProvider.now, to: nextEvent.event.start)

                guard let minutes = diff.minute, let seconds = diff.second else { return nil }

                // play at 5 minutes
                if minutes == 5, seconds == 0, startAt5min {
                    return .ping
                }

                // play at 30 seconds to start
                if minutes == 0, seconds == 30 {
                    return .ping
                }

                return nil
            }
            .throttle(.seconds(1), scheduler: scheduler)
            .bind {
                soundPlayer.play($0)
            }
            .disposed(by: disposeBag)

        let shouldCompact = Observable
            .combineLatest(settings.eventStatusItemDetectNotch, screenProvider.hasNotchObservable)
            .map { $0 && $1 }
            .distinctUntilChanged()

        title = Observable
            .combineLatest(
                nextEvent.skipNil(),
                settings.showEventStatusItemTitle,
                settings.hiddenEventStatusItemTitleCalendars,
                settings.eventStatusItemLength,
                shouldCompact,
                settings.eventStatusItemNotchLength
            )
            .map { next, showTitle, hiddenCalendars, length, shouldCompact, notchLength in

                let isTitleEnabled = showTitle && !next.grouped.contains {
                    hiddenCalendars.contains($0.calendar.id)
                }
                let title = isTitleEnabled ? next.event.title : eventTitle(for: type, count: next.grouped.count)

                let maxLength = shouldCompact ? notchLength : length

                guard title.count > maxLength else { return title }

                let shorten = title.prefix(maxLength).trimmed
                guard !shorten.isEmpty else { return "" }
                return "\(shorten)."
            }
            .distinctUntilChanged()

        isTitleVisible = title.map(\.isEmpty.isFalse).distinctUntilChanged()

        let dateFormatter = DateComponentsFormatter()
        dateFormatter.calendar = dateProvider.calendar
        dateFormatter.unitsStyle = .abbreviated
        dateFormatter.maximumUnitCount = 2

        time = nextEventTickingObservable
            .skipNil()
            .map { [dateProvider] nextEvent in

                let event = nextEvent.event
                let isInProgress = nextEvent.isInProgress

                var date = isInProgress && !event.type.isReminder ? event.end : event.start

                let diff = dateProvider.calendar.dateComponents([.day, .minute, .second], from: dateProvider.now, to: date)

                dateFormatter.allowedUnits = [.hour, .minute]

                if abs(diff.day!) > 0 {
                    dateFormatter.allowedUnits = [.day]
                }
                else if diff.minute == 0, diff.second! <= 30 {
                    dateFormatter.allowedUnits = [.second]
                }
                else if diff.second! > 0 {
                    dateProvider.calendar.date(byAdding: .minute, value: 1, to: date).map { date = $0 }
                }

                let time: String

                if !isInProgress {
                    time = Strings.Formatter.Date.Relative.in(
                        dateFormatter.string(from: dateProvider.now, to: date) ?? ""
                    )
                }
                else if event.type.isReminder {
                    time = Strings.Formatter.Date.Relative.ago(
                        dateFormatter.string(from: date, to: dateProvider.now) ?? ""
                    )
                }
                else {
                    time = Strings.Formatter.Date.Relative.left(
                        dateFormatter.string(from: dateProvider.now, to: date) ?? ""
                    )
                }

                return time
            }
            .distinctUntilChanged()

        hasEvent = nextEventTickingObservable
            .map(\.isNotNil)
            .distinctUntilChanged()

        actionCallback
            .compactMap {
                if case .event(let event, .skip) = $0 { event } else { nil }
            }
            .batch(timeSpan: .milliseconds(1), scheduler: scheduler)
            .withLatestFrom(skippedEvents) { ($0, $1) }
            .map { event, skipped in
                let result = skipped + event.map(Skipped.init)
                return result.suffix(MAX_SKIPPED)
            }
            .bind(to: skippedEvents)
            .disposed(by: disposeBag)

        let visiblePositionKey = statusItemPreferredPositionKey(statusItemName, .visible)
        let savedPositionKey = statusItemPreferredPositionKey(statusItemName, .saved)

        localStorage.rx.observe(Int.self, visiblePositionKey, options: [.new])
            .skipNil()
            .filter { $0 > 0 }
            .distinctUntilChanged()
            .bind {
                localStorage.set($0, forKey: savedPositionKey)
            }
            .disposed(by: disposeBag)
    }

    var statusItemName: String {
        switch type {
        case .event:
            StatusItemName.event
        case .reminder:
            StatusItemName.reminder
        }
    }

    var preferredPositionKey: String {
        statusItemPreferredPositionKey(statusItemName, .visible)
    }

    var savedPreferredPositionKey: String {
        statusItemPreferredPositionKey(statusItemName, .saved)
    }

    func restorePreferredPosition() {
        restoreStatusItemPreferredPosition(statusItemName, in: localStorage)
    }

    // Reuses the event currently shown by the status item, so it's a no-op while the item
    // is hidden and naturally skips conflicting events (their merged group has no link).
    func openNextEventLink() {
        guard
            let event = try? nextEvent.value()?.event,
            let link = event.detectLink(using: workspace)
        else { return }

        workspace.open(link)
    }

    func makeContextMenuViewModel() -> (any ContextMenuViewModel)? {
        guard
            let event = try? nextEvent.value()?.event,
            !event.id.isEmpty
        else { return nil }

        return ContextMenuFactory.makeViewModel(
            event: event,
            dateProvider: dateProvider,
            calendarService: calendarService,
            workspace: workspace,
            source: .menubar,
            callback: actionCallback.asObserver()
        )
    }

    func makeDetailsViewModel() -> EventDetailsViewModel? {
        guard
            let event = try? nextEvent.value()?.event,
            !event.id.isEmpty
        else { return nil }

        return .init(
            source: .menubar,
            event: event,
            dateProvider: dateProvider,
            calendarService: calendarService,
            geocoder: geocoder,
            weatherService: weatherService,
            workspace: workspace,
            networkProvider: networkProvider,
            localStorage: localStorage,
            clipboard: clipboard,
            settings: settings,
            isShowingObserver: isShowingDetailsModal.asObserver(),
            callback: actionCallback.asObserver(),
            scheduler: scheduler
        )
    }

    func makeEventListViewModel() -> EventListViewModel? {
        // This is just the initial condition to open the list
        // After that, it will respond to updates until closed
        guard
            let current = try? nextEvent.value(),
            current.event.id.isEmpty,
            current.grouped.count > 1
        else { return nil }

        let events = self.nextEvent.map {
            DateEvents(date: $0?.event.start ?? Date(), events: $0?.grouped ?? [])
        }

        return .init(
            source: .menubar,
            eventsObservable: events,
            isShowingDetailsModal: isShowingDetailsModal,
            callback: actionCallback.asObserver(),
            dateProvider: dateProvider,
            calendarService: calendarService,
            geocoder: geocoder,
            weatherService: weatherService,
            workspace: workspace,
            networkProvider: networkProvider,
            localStorage: localStorage,
            clipboard: clipboard,
            settings: settings,
            viewDidAppear: .empty(),
            scheduler: MainScheduler.instance,
            refreshScheduler: MainScheduler.instance,
            eventsScheduler: MainScheduler.instance
        )
    }
}

private func fakeEvent(
    externalId: String,
    start: Date,
    end: Date,
    title: String,
    type: EventType,
    color: NSColor
) -> EventModel {

    EventModel(
        id: "",
        externalId: externalId,
        start: start,
        end: end,
        title: title,
        location: nil,
        coordinates: nil,
        notes: nil,
        url: nil,
        isAllDay: false,
        type: type,
        calendar: .init(
            id: "",
            account: .init(title: "", email: nil),
            title: "",
            color: color,
            isSubscribed: false,
            allowsContentModifications: false
        ),
        participants: [],
        timeZone: nil,
        hasRecurrenceRules: false,
        priority: nil,
        attachments: [],
        flagged: false,
        tags: []
    )
}

private func makeEventsGroup(
    _ type: NextEventType,
    _ items: [EventModel],
    _ calendarService: CalendarServiceProviding,
    _ workspace: WorkspaceServiceProviding
) -> EventModel? {

    guard let first = items.first else { return nil }

    guard Set(items.map(\.title)).count > 1 else {
        return items.first {
            $0.detectLink(using: workspace) != nil
        } ?? first
    }

    let calendarType = switch (type) {
        case .event: CalendarEntityType.event
        case .reminder: CalendarEntityType.reminder
    }

    let color: NSColor

    if Set(items.map(\.calendar.color)).count == 1 {
        color = first.calendar.color
    }
    else if let defaultCalendar = calendarService.defaultCalendar(forNew: calendarType),
       items.contains(where: { $0.calendar.id == defaultCalendar.id }) {

        color = defaultCalendar.color
    }
    else {
        color = .controlAccentColor
    }

    let title = eventTitle(for: type, count: items.count)

    return fakeEvent(
        externalId: first.externalId,
        start: first.start,
        end: items.map(\.end).max()!,
        title: title,
        type: first.type,
        color: color,
    )
}

private func eventTitle(for type: NextEventType, count: Int) -> String {
    switch (count, type) {
        case (1, .event):
            Strings.Formatter.Events.singular
        case (_, .event):
            Strings.Formatter.Events.plural(count)

        case (1, .reminder):
            Strings.Formatter.Reminders.singular
        case (_, .reminder):
            Strings.Formatter.Reminders.plural(count)
    }
}
