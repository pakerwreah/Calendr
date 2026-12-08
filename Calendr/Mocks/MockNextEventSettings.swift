//
//  MockNextEventSettings.swift
//  Calendr
//
//  Created by Paker on 07/04/24.
//

#if DEBUG

import RxSwift

class MockNextEventSettings: MockEventListSettings, NextEventSettings {

    let isPresented: Observable<Bool>
    let toggleIsPresented: AnyObserver<Bool>

    let toggleStatusItem: AnyObserver<Bool>
    let showEventStatusItem: Observable<Bool>

    let toggleStatusItemIgnoreMaybe: AnyObserver<Bool>
    let eventStatusItemIgnoreMaybe: Observable<Bool>

    let toggleEventStatusItemTitle: AnyObserver<Bool>
    let showEventStatusItemTitle: Observable<Bool>
    let hiddenEventStatusItemTitleCalendarsObserver: AnyObserver<[String]>
    let hiddenEventStatusItemTitleCalendars: Observable<[String]>

    let eventStatusItemCheckRangeObserver: AnyObserver<Int>
    let eventStatusItemCheckRange: Observable<Int>

    let toggleEventStatusItemFlashing: AnyObserver<Bool>
    let eventStatusItemFlashing: Observable<Bool>

    let toggleEventStatusItemSound: AnyObserver<Bool>
    let eventStatusItemSound: Observable<Bool>

    let toggleEventStatusItemAttentionStartAt5min: AnyObserver<Bool>
    let eventStatusItemAttentionStartAt5min: Observable<Bool>

    let toggleFullScreenEvent: AnyObserver<Bool>
    let showFullScreenEvent: Observable<Bool>

    let fullScreenEventAlertRangeObserver: AnyObserver<Int>
    let fullScreenEventAlertRange: Observable<Int>

    let eventStatusItemLengthObserver: AnyObserver<Int>
    let eventStatusItemLength: Observable<Int>

    let toggleEventStatusItemDetectNotch: AnyObserver<Bool>
    let eventStatusItemDetectNotch: Observable<Bool>

    let eventStatusItemNotchLengthObserver: AnyObserver<Int>
    let eventStatusItemNotchLength: Observable<Int>

    let eventStatusItemTextScaling: Observable<Double>

    init(
        isPresented: Bool = false,
        showItem: Bool = true,
        showTitle: Bool = true,
        hiddenTitleCalendars: [String] = [],
        ignoreMaybe: Bool = false,
        checkRange: Int = 18,
        flashing: Bool = false,
        sound: Bool = false,
        attentionStartAt5min: Bool = true,
        fullScreen: Bool = false,
        fullScreenRange: Int = 0,
        textScaling: Double = 1,
        length: Int = 18,
        detectNotch: Bool = false,
        notchLength: Int = 6,
        showPastEvents: Bool = true,
        showOverdueReminders: Bool = true,
        showAllDayDetails: Bool = true
    ) {
        (self.isPresented, toggleIsPresented) = BehaviorSubject.pipe(value: isPresented)
        (showEventStatusItem, toggleStatusItem) = BehaviorSubject.pipe(value: showItem)
        (showEventStatusItemTitle, toggleEventStatusItemTitle) = BehaviorSubject.pipe(value: showTitle)
        (hiddenEventStatusItemTitleCalendars, hiddenEventStatusItemTitleCalendarsObserver) = BehaviorSubject.pipe(value: hiddenTitleCalendars)
        (eventStatusItemIgnoreMaybe, toggleStatusItemIgnoreMaybe) = BehaviorSubject.pipe(value: ignoreMaybe)
        (eventStatusItemCheckRange, eventStatusItemCheckRangeObserver) = BehaviorSubject.pipe(value: checkRange)
        (eventStatusItemFlashing, toggleEventStatusItemFlashing) = BehaviorSubject.pipe(value: flashing)
        (eventStatusItemSound, toggleEventStatusItemSound) = BehaviorSubject.pipe(value: sound)
        (eventStatusItemAttentionStartAt5min, toggleEventStatusItemAttentionStartAt5min) = BehaviorSubject.pipe(value: attentionStartAt5min)
        (showFullScreenEvent, toggleFullScreenEvent) = BehaviorSubject.pipe(value: fullScreen)
        (fullScreenEventAlertRange, fullScreenEventAlertRangeObserver) = BehaviorSubject.pipe(value: fullScreenRange)
        (eventStatusItemLength, eventStatusItemLengthObserver) = BehaviorSubject.pipe(value: length)
        (eventStatusItemDetectNotch, toggleEventStatusItemDetectNotch) = BehaviorSubject.pipe(value: detectNotch)
        (eventStatusItemNotchLength, eventStatusItemNotchLengthObserver) = BehaviorSubject.pipe(value: notchLength)
        eventStatusItemTextScaling = .just(textScaling)

        super.init(
            showPastEvents: showPastEvents,
            showOverdueReminders: showOverdueReminders,
            showAllDayDetails: showAllDayDetails
        )
    }
}

#endif
