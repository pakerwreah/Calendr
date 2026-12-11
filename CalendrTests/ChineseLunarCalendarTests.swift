//
//  ChineseLunarCalendarTests.swift
//  CalendrTests
//
//  Created by Paker on 29/08/2026.
//  Authored by Boni (imboni)
//

import AppKit
import Foundation
import Testing
@testable import Calendr

@Suite class ChineseLunarCalendarTests {
    
    @Test func testLunarDayFormatting() {
        // Test various known dates and their lunar equivalents
        // 2026-02-17 is the first day of the Chinese New Year (Year of the Horse)
        let date1: Date = .make(year: 2026, month: 2, day: 17)
        let lunar1 = makeLunarDate(from: date1)
        #expect(lunar1?.text == "正月") // First day of first month shows month name
        #expect(lunar1?.fullText == "正月初一")

        // 2026-02-18 is the second day of the first lunar month
        let date2: Date = .make(year: 2026, month: 2, day: 18)
        let lunar2 = makeLunarDate(from: date2)
        #expect(lunar2?.text == "初二")
        #expect(lunar2?.fullText == "正月初二")

        // 2026-02-26 is the tenth day of the first lunar month
        let date3: Date = .make(year: 2026, month: 2, day: 26)
        let lunar3 = makeLunarDate(from: date3)
        #expect(lunar3?.text == "初十")
        #expect(lunar3?.fullText == "正月初十")

        // 2026-03-08 is the twentieth day of the first lunar month
        let date4: Date = .make(year: 2026, month: 3, day: 8)
        let lunar4 = makeLunarDate(from: date4)
        #expect(lunar4?.text == "二十")
        #expect(lunar4?.fullText == "正月二十")
    }

    @Test func testLunarMonthNames() {
        // Test the first day of different lunar months
        // 2026-03-19 is the first day of the second lunar month
        let date1: Date = .make(year: 2026, month: 3, day: 19)
        let lunar1 = makeLunarDate(from: date1)
        #expect(lunar1?.text == "二月")
        #expect(lunar1?.fullText == "二月初一")

        // 2026-04-17 is the first day of the third lunar month
        let date2: Date = .make(year: 2026, month: 4, day: 17)
        let lunar2 = makeLunarDate(from: date2)
        #expect(lunar2?.text == "三月")
        #expect(lunar2?.fullText == "三月初一")
    }
    
    @Test func testLeapMonthFormatting() {
        // 2023 has a leap second month (闰二月)
        // 2023-03-22 is the first day of the leap second month
        let date: Date = .make(year: 2023, month: 3, day: 22)
        let lunar = makeLunarDate(from: date)
        #expect(lunar?.text == "闰二月")
        #expect(lunar?.fullText == "闰二月初一")
    }
    
    @Test func testLunarCalendarInViewModel_withLunarCalendarEnabled() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makePlugin(for: date)

        #expect(plugin.text == "正月")
    }

    @Test func testGregorianDayNumberFormat() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let vm = makeViewModel(for: date)

        // Gregorian day should still be 17
        #expect(vm.text == "17")

        // Lunar date should be the month name
        #expect(vm.plugin?.text == "正月")
    }

    @Test func testSolarTermsFormatting() {
        let date1: Date = .make(year: 2026, month: 2, day: 17)
        let solar1 = ChineseSolarTerm(from: date1)?.text
        #expect(solar1 == nil)

        let date2: Date = .make(year: 2026, month: 2, day: 18)
        let solar2 = ChineseSolarTerm(from: date2)?.text
        #expect(solar2 == "雨水")
    }

    @Test func testSolarTermShouldSupersedeLunarDay() {
        let date: Date = .make(year: 2026, month: 2, day: 18)

        let plugin = makePlugin(for: date)
        #expect(plugin.text == "雨水")
    }

    @Test(arguments: [
        ("元旦", "元旦"),
        ("除夕", "除夕"),
        ("春节", "春节"),
        ("春节假期", "春节"),
        ("清明", "清明"),
        ("清明节", "清明"),
        ("劳动", "劳动节"),
        ("劳动节", "劳动节"),
        ("端午", "端午节"),
        ("端午节", "端午节"),
        ("中秋", "中秋节"),
        ("中秋节", "中秋节"),
        ("国庆", "国庆节"),
        ("国庆节", "国庆节"),
    ])
    func testHolidayMapping(_ title: String, _ expected: String) {
        #expect(ChineseHoliday(from: title)?.text == expected)
    }

    @Test(arguments: [
        "",
        "圣诞节",
        "Holiday",
        "春节补班",
        "国庆节调休上班",
        "班",
    ])
    func testHolidayMapping_returnsNil(_ title: String) {
        #expect(ChineseHoliday(from: title) == nil)
    }

    @Test func testHolidayShouldSupersedeLunarDay() {
        // 2026-02-17 is Chinese New Year (正月)
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makePlugin(for: date, holidays: ["春节"])
        #expect(plugin.text == "春节")
        #expect(plugin.textColor == .systemRed)
    }

    @Test func testHolidayShouldSupersedeSolarTerm() {
        // 2026-02-18 is 雨水
        let date: Date = .make(year: 2026, month: 2, day: 18)

        let plugin = makePlugin(for: date, holidays: ["春节"])
        #expect(plugin.text == "春节")
        #expect(plugin.textColor == .systemRed)
    }

    @Test func testHolidayIgnoredWhenEventsDoNotMatch() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makePlugin(for: date, holidays: ["Some holiday"])
        #expect(plugin.text == "正月")
    }

    @Test func testHolidayUsesFirstMatchingEvent() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makePlugin(for: date, holidays: ["Meeting", "春节补班", "春节", "元旦"])
        #expect(plugin.text == "春节")
    }

    @Test func testHolidayPlugin_withChineseHolidayFromRegularCalendar_shouldNotDisplayChineseHoliday() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makeViewModel(for: date, events: ["春节"])
        #expect(plugin.plugin?.text == "正月")
        #expect(plugin.plugin?.textColor == .secondaryLabelColor)
    }

    @Test func testHolidayPlugin_withChineseHolidayFromRegularCalendar_withGregorianHoliday_shouldNotDisplayChineseHoliday() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let plugin = makeViewModel(for: date, events: ["春节"], holidays: ["Holiday"])
        #expect(plugin.plugin?.text == "正月")
        #expect(plugin.plugin?.textColor == .secondaryLabelColor)
    }

    @Test func testHolidayPlugin_doesNotHighlightGregorianDay() {
        let date: Date = .make(year: 2026, month: 2, day: 17)

        let vm = makeViewModel(for: date, holidays: ["春节"])

        #expect(vm.text == "17")
        #expect(vm.textColor == .headerTextColor)
        #expect(vm.plugin?.text == "春节")
        #expect(vm.plugin?.textColor == .systemRed)
        #expect(vm.plugin?.replaceHoliday == true)
    }

    private func makeLunarDate(from date: Date) -> ChineseLunarDate? {
        ChineseLunarDate(
            from: date,
            timeZone: .utc
        )
    }

    private func makePlugin(
        for date: Date,
        holidays: [String] = []
    ) -> ChineseCalendarCellPlugin {
        ChineseCalendarCellPlugin(
            for: date,
            holidays: holidays,
            timeZone: .utc
        )
    }

    private func makeViewModel(
        for date: Date,
        events: [String] = [],
        holidays: [String] = []
    ) -> CalendarCellViewModel {
        .init(
            date: date,
            inMonth: true,
            isToday: false,
            isSelected: false,
            isHovered: false,
            events: events.map { .make(title: $0) },
            isHoliday: !holidays.isEmpty,
            dotsStyle: .none,
            calendar: .gregorian,
            plugin: ChineseCalendarCellPlugin(
                for: date,
                holidays: holidays,
                timeZone: .utc
            ).eraseToAnyPlugin()
        )
    }
}
