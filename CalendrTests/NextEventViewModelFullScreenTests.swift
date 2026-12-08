//
//  NextEventViewModelFullScreenTests.swift
//  CalendrTests
//
//  Created by Paker on 01/06/2026.
//

import Foundation
import RxSwift
import Testing
@testable import Calendr

class NextEventViewModelFullScreenTests {

    let disposeBag = DisposeBag()

    let calendarsSubject = BehaviorSubject<[String]>(value: [])

    let localStorage = MockLocalStorageProvider()
    let settings = MockNextEventSettings()
    let dateProvider = MockDateProvider()
    let calendarService = MockCalendarServiceProvider()
    let geocoder = MockGeocodeServiceProvider()
    let weatherService = MockWeatherServiceProvider()
    let workspace = MockWorkspaceServiceProvider()
    let networkProvider = MockNetworkServiceProvider()
    let screenProvider = MockScreenProvider()
    let scheduler = HistoricalScheduler()
    let soundPlayer = MockSoundProvider()

    func makeViewModel(type: NextEventType) -> NextEventViewModel {
        .init(
            type: type,
            localStorage: localStorage,
            clipboard: .shared,
            soundPlayer: soundPlayer,
            settings: settings,
            nextEventCalendars: calendarsSubject,
            dateProvider: dateProvider,
            calendarService: calendarService,
            geocoder: geocoder,
            weatherService: weatherService,
            workspace: workspace,
            networkProvider: networkProvider,
            screenProvider: screenProvider,
            isShowingDetailsModal: .init(value: false),
            scheduler: scheduler
        )
    }

    var now: Date {
        dateProvider.now
    }

    init() {

        localStorage.reset()

        dateProvider.m_calendar.locale = Locale(identifier: "en_US")
    }

    @Test func testNextEvent_isInProgress_withFullScreenDisabled_shouldNotPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(false)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_isInProgress_withFullScreenToggledOn_shouldPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(false)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen == nil)

        settings.toggleFullScreenEvent.onNext(true)

        #expect(fullScreen != nil)
    }

    @Test func testNextEvent_isNotInProgress_shouldNotPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 10, end: now - 5)
        ])

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_isInProgress_shouldPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen != nil)
    }

    @Test func testNextEvent_shouldPublishFullScreenAtConfiguredRange() {

        dateProvider.now = .make(year: 2021, month: 1, day: 1, hour: 11, minute: 54, second: 59)
        settings.toggleFullScreenEvent.onNext(true)
        settings.fullScreenEventAlertRangeObserver.onNext(5)

        let viewModel = makeViewModel(type: .event)
        var fullScreen: EventFullScreenViewModel?
        var publishedCount = 0

        viewModel.fullScreenViewModel
            .bind {
                fullScreen = $0

                if $0 != nil { publishedCount += 1 }
            }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(
                start: .make(year: 2021, month: 1, day: 1, hour: 12),
                end: .make(year: 2021, month: 1, day: 1, hour: 13)
            )
        ])

        #expect(fullScreen == nil)

        dateProvider.add(1, .second)
        scheduler.advance(1, .second)

        #expect(fullScreen != nil)
        #expect(publishedCount == 1)

        let earlyAlert = fullScreen

        dateProvider.add(5, .minute)
        scheduler.advance(5, .minute)

        #expect(fullScreen === earlyAlert)
        #expect(publishedCount == 1)
    }

    @Test func testNextEvent_withZeroFullScreenRange_shouldPublishAtStart() {

        dateProvider.now = .make(year: 2021, month: 1, day: 1, hour: 11, minute: 59, second: 59)
        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)
        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: .make(year: 2021, month: 1, day: 1, hour: 12))
        ])

        #expect(fullScreen == nil)

        dateProvider.add(1, .second)
        scheduler.advance(1, .second)

        #expect(fullScreen != nil)
    }

    @Test func testNextEvent_changingFullScreenRange_shouldUpdateAlert() {

        dateProvider.now = .make(year: 2021, month: 1, day: 1, hour: 11, minute: 50)
        settings.toggleFullScreenEvent.onNext(true)
        settings.fullScreenEventAlertRangeObserver.onNext(5)

        let viewModel = makeViewModel(type: .event)
        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: .make(year: 2021, month: 1, day: 1, hour: 12))
        ])

        #expect(fullScreen == nil)

        settings.fullScreenEventAlertRangeObserver.onNext(10)

        #expect(fullScreen != nil)

        settings.fullScreenEventAlertRangeObserver.onNext(0)

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_withSettingsPresented_shouldPublishLatestAlertWhenClosed() {

        dateProvider.now = .make(year: 2021, month: 1, day: 1, hour: 11, minute: 55)
        settings.toggleFullScreenEvent.onNext(true)
        settings.fullScreenEventAlertRangeObserver.onNext(5)
        settings.toggleIsPresented.onNext(true)

        let viewModel = makeViewModel(type: .event)
        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(externalId: "1", start: .make(year: 2021, month: 1, day: 1, hour: 12), title: "Event 1")
        ])

        #expect(fullScreen == nil)

        calendarService.changeEvents([
            .make(externalId: "2", start: .make(year: 2021, month: 1, day: 1, hour: 12), title: "Event 2")
        ])

        #expect(fullScreen == nil)

        settings.toggleIsPresented.onNext(false)

        #expect(fullScreen?.title == "Event 2")
    }

    @Test func testNextEvent_endsWhileSettingsPresented_shouldNotPublishAlertWhenClosed() {

        dateProvider.now = .make(year: 2021, month: 1, day: 1, hour: 11, minute: 55)
        settings.toggleFullScreenEvent.onNext(true)
        settings.fullScreenEventAlertRangeObserver.onNext(5)
        settings.toggleIsPresented.onNext(true)

        let viewModel = makeViewModel(type: .event)
        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(
                start: .make(year: 2021, month: 1, day: 1, hour: 12),
                end: .make(year: 2021, month: 1, day: 1, hour: 12, minute: 1)
            )
        ])

        dateProvider.add(6, .minute)
        scheduler.advance(6, .minute)

        settings.toggleIsPresented.onNext(false)

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_isInProgress_isOverdueReminder_shouldNotPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .reminder)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 10, type: .reminder(completed: false))
        ])

        #expect(fullScreen == nil)
    }

    // local id is not guaranteed to be stable
    @Test func testNextEvent_isInProgress_eventIdChanged_shouldNotReplayFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 1)
        ])

        #expect(fullScreen != nil)

        let lastValue = fullScreen

        calendarService.changeEvents([
            .make(id: "2", externalId: "1", start: now, end: now + 1)
        ])

        #expect(fullScreen === lastValue)
    }

    // we don't care if someone accept / decline the event
    @Test func testNextEvent_isInProgress_participantsChanged_shouldNotReplayFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        let participants = [Participant.make(name: "John", status: .accepted)]

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 1, participants: participants)
        ])

        #expect(fullScreen != nil)

        let lastValue = fullScreen

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 1, participants: [
                .make(name: "John", status: .declined)
            ])
        ])

        #expect(fullScreen === lastValue)
    }

    // time doesn't matter, we only care if the meeting is in progress or not
    @Test func testNextEvent_isInProgress_timeChanged_shouldNotReplayFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 1)
        ])

        #expect(fullScreen != nil)

        let lastValue = fullScreen

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 2)
        ])

        #expect(fullScreen === lastValue)
    }

    @Test func testNextEvent_eventRescheduled_shouldPublishNilFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now, end: now + 1)
        ])

        #expect(fullScreen != nil)

        calendarService.changeEvents([
            .make(start: now + 1, end: now + 2)
        ])

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_eventEnded_shouldPublishNilFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now, end: now + 1)
        ])

        #expect(fullScreen != nil)

        dateProvider.add(1, .second)
        scheduler.advance(1, .second)

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_isInProgress_externalIdChanged_shouldPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(externalId: "1", start: now, end: now + 1, title: "Event 1")
        ])

        #expect(fullScreen?.title == "Event 1")

        calendarService.changeEvents([
            .make(externalId: "2", start: now, end: now + 1, title: "Event 2")
        ])

        #expect(fullScreen?.title == "Event 2")
    }

    @Test func testNextEvent_isInProgress_withScreenLocked_shouldNotPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)
        screenProvider.isLockedObserver.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen == nil)
    }

    @Test func testNextEvent_isInProgress_withScreenUnlocked_shouldPublishFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)
        screenProvider.isLockedObserver.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen == nil)

        screenProvider.isLockedObserver.onNext(false)

        #expect(fullScreen != nil)
    }

    @Test func testNextEvent_isInProgress_withScreenUnlocked_shouldPublishLatestFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)
        screenProvider.isLockedObserver.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(externalId: "1", start: now - 1, end: now + 1, title: "Event 1")
        ])

        #expect(fullScreen == nil)

        calendarService.changeEvents([
            .make(externalId: "2", start: now - 1, end: now + 1, title: "Event 2")
        ])

        #expect(fullScreen == nil)

        screenProvider.isLockedObserver.onNext(false)

        #expect(fullScreen?.title == "Event 2")
    }

    @Test func testNextEvent_isInProgress_withScreenUnlockedThenLocked_shouldNotPublishNilFullScreenViewModel() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(start: now - 1, end: now + 1)
        ])

        #expect(fullScreen != nil)

        screenProvider.isLockedObserver.onNext(true)

        #expect(fullScreen != nil)
    }

    @Test func testNextEvent_withFullScreenViewModel_onSkip_shouldSkipEventsWithSameExternalId() {

        settings.toggleFullScreenEvent.onNext(true)

        let viewModel = makeViewModel(type: .event)

        var fullScreen: EventFullScreenViewModel?

        viewModel.fullScreenViewModel
            .bind { fullScreen = $0 }
            .disposed(by: disposeBag)

        calendarService.changeEvents([
            .make(id: "1", externalId: "1", start: now, end: now + 1, title: "Event 1"),
            .make(id: "2", externalId: "1", start: now, end: now + 1, title: "Event 1"),
            .make(id: "3", externalId: "2", start: now, end: now + 2, title: "Event 2"),
            .make(id: "4", externalId: "3", start: now, end: now + 3, title: "Event 3"),
        ])

        #expect(fullScreen?.title == "Event 1")
        #expect(viewModel.title.lastValue() == "4 events")
        #expect(viewModel.hasEvent.lastValue() == true)

        fullScreen?.onAppear()
        scheduler.advance(.seconds(2))

        fullScreen?.skip()
        scheduler.advance(.milliseconds(1))

        #expect(fullScreen?.title == "Event 2")
        #expect(viewModel.title.lastValue() == "2 events")
        #expect(viewModel.hasEvent.lastValue() == true)

        fullScreen?.onAppear()
        scheduler.advance(.seconds(2))

        fullScreen?.skip()
        scheduler.advance(.milliseconds(1))

        #expect(fullScreen?.title == "Event 3")
        #expect(viewModel.title.lastValue() == "Event 3")
        #expect(viewModel.hasEvent.lastValue() == true)

        fullScreen?.onAppear()
        scheduler.advance(.seconds(2))

        fullScreen?.skip()
        scheduler.advance(.milliseconds(1))

        #expect(fullScreen == nil)
        #expect(viewModel.title.lastValue() == nil)
        #expect(viewModel.hasEvent.lastValue() == false)
    }
}
