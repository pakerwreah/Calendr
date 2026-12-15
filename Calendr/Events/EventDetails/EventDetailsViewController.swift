//
//  EventDetailsViewController.swift
//  Calendr
//
//  Created by Paker on 11/03/2021.
//

import Cocoa
import MapKit
import WeatherKit
import RxSwift

class EventDetailsViewController: NSViewController, PopoverDelegate, MKMapViewDelegate, NSTextViewDelegate {

    private let disposeBag = DisposeBag()

    private let scrollView = NSScrollView()
    private let browserPicker: BrowserPicker
    private let contentStackView = NSStackView(.vertical)
    private let participantsStackView = NSStackView(.vertical)
    private let detailsStackView = NSStackView(.vertical)
    private let footerStackView = NSStackView(.horizontal)
    private let linkBtn = ImageButton()
    private let copyLinkBtn = ImageButton()

    private let titleLabel = Label()
    private let urlLabel = Label(align: .left)
    private let locationLabel = Label()
    private let durationLabel = Label()
    private let notesTextView = NSTextView()
    private let meetingInfoTextView = NSTextView()
    private let meetingInfoScrollView = NSScrollView()

    private let openButton = NSButton()
    private let skipButton = NSButton()
    private let optionsButton = NSButton()

    private let viewModel: EventDetailsViewModel

    private lazy var notesHeightConstraint = notesTextView.height(equalTo: 0)
    private lazy var meetingInfoHeightConstraint = meetingInfoTextView.height(equalTo: 0)
    private lazy var meetingInfoScrollViewHeightConstraint = meetingInfoScrollView.contentView.height(lessThanOrEqualTo: 150)

    init(viewModel: EventDetailsViewModel) {

        self.viewModel = viewModel

        browserPicker = BrowserPicker(viewModel: viewModel.browserPickerViewModel)

        super.init(nibName: nil, bundle: nil)

        setUpBindings()
    }

    override func viewDidLoad() {

        super.viewDidLoad()

        view.width(lessThanOrEqualTo: 400 * Scaling.current)
        view.width(greaterThanOrEqualTo: 250 * Scaling.current)
        view.width(greaterThanOrEqualTo: view.heightAnchor, multiplier: 0.5, priority: .dragThatCanResizeWindow)

        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        scrollView.drawsBackground = false
        scrollView.documentView = detailsStackView.forAutoLayout()
        scrollView.contentView.edges(equalTo: scrollView)
        scrollView.contentView.top(equalTo: detailsStackView)
        scrollView.contentView.leading(equalTo: detailsStackView)
        scrollView.contentView.trailing(equalTo: detailsStackView)
        scrollView.contentView.height(equalTo: detailsStackView, priority: .dragThatCanResizeWindow)
        scrollView.contentView.height(lessThanOrEqualTo: 0.8 * NSScreen.main!.visibleFrame.height)

        detailsStackView.edgeInsets = .init(horizontal: 12)
        detailsStackView.setHuggingPriority(.required, for: .horizontal)

        contentStackView.addArrangedSubview(scrollView)
        contentStackView.spacing = 8
        contentStackView.setHuggingPriority(.required, for: .vertical)

        detailsStackView.setHuggingPriority(.required, for: .vertical)

        view.addSubview(contentStackView)

        contentStackView.edges(equalTo: view, margins: .init(vertical: 12))

        meetingInfoScrollView.hasVerticalScroller = true
        meetingInfoScrollView.scrollerStyle = .overlay
        meetingInfoScrollView.drawsBackground = false
        meetingInfoScrollView.documentView = meetingInfoTextView.forAutoLayout()
        meetingInfoScrollView.contentView.edges(equalTo: meetingInfoScrollView)
        meetingInfoScrollView.contentView.top(equalTo: meetingInfoTextView)
        meetingInfoScrollView.contentView.leading(equalTo: meetingInfoTextView)
        meetingInfoScrollView.contentView.trailing(equalTo: meetingInfoTextView, constant: 10)
        meetingInfoScrollView.contentView.height(equalTo: meetingInfoTextView, priority: .defaultHigh)


        setUpLink()
        setUpOpen()
        setUpSkip()
        setUpOptions()
        setUpLabels()

        addInformation()
        addParticipants()
        addNotes()
        addAttachments()
        addFooter()
    }

    private func setUpLink() {

        guard let link = viewModel.link else {
            linkBtn.isHidden = true
            browserPicker.isHidden = true
            copyLinkBtn.isHidden = true
            return
        }

        copyLinkBtn.bezelStyle = .accessoryBar
        copyLinkBtn.contentTintColor = .secondaryLabelColor
        copyLinkBtn.refusesFirstResponder = true
        copyLinkBtn.width(equalTo: 10)

        copyLinkBtn.rx.tap
            .bind(to: viewModel.copyLinkTapped)
            .disposed(by: disposeBag)

        viewModel.copyLinkState
            .map {
                switch $0 {
                    case .copy: Icons.EventDetails.copy
                    case .copied: Icons.EventDetails.copied
                }
            }
            .bind(to: copyLinkBtn.rx.image)
            .disposed(by: disposeBag)

        viewModel.isInProgress
            .observe(on: MainScheduler.instance)
            .bind { [linkBtn] isInProgress in
                if link.isMeeting {
                    linkBtn.image = isInProgress ? Icons.Event.video_fill : Icons.Event.video
                } else {
                    linkBtn.image = Icons.Event.link
                }
                linkBtn.contentTintColor = isInProgress ? .controlAccentColor : .secondaryLabelColor
            }
            .disposed(by: disposeBag)

        linkBtn.rx.tap
            .bind(to: viewModel.linkTapped)
            .disposed(by: disposeBag)
    }

    private func setUpOpen() {

        addOpenButton()

        openButton.rx.tap
            .bind(to: viewModel.openTapped)
            .disposed(by: disposeBag)
    }

    private func setUpSkip() {
        guard viewModel.showSkip else { return }

        addSkipButton()

        skipButton.rx.tap
            .bind(to: viewModel.skipTapped)
            .disposed(by: disposeBag)
    }

    private func setUpOptions() {

        guard let contextMenuViewModel = viewModel.makeContextMenuViewModel() else { return }

        switch viewModel.type {

        case .event(.accepted):
            addEventStatusButton(icon: Icons.EventStatus.accepted, color: .systemGreen, title: Strings.Event.Status.accepted)

        case .event(.maybe):
            addEventStatusButton(icon: Icons.EventStatus.maybe, color: .systemOrange, title: Strings.Event.Status.maybe)

        case .event(.pending):
            addEventStatusButton(icon: Icons.EventStatus.pending, color: .systemGray, title: Strings.Event.Status.pending)

        case .event(.declined):
            addEventStatusButton(icon: Icons.EventStatus.declined, color: .systemRed, title: Strings.Event.Status.declined)

        case .reminder:
            addReminderOptionsButton()

        default:
            return assertionFailure("That's weird, we should not have a view model in this case.")
        }

        createOptionsMenu(contextMenuViewModel)
    }

    private func createOptionsMenu(_ viewModel: some ContextMenuViewModel) {

        let menu = ContextMenu(viewModel: viewModel)

        optionsButton.rx.tap.bind { [optionsButton] in
            menu.popUp(
                positioning: nil,
                at: NSPoint(x: 0, y: optionsButton.bounds.height),
                in: optionsButton
            )
        }
        .disposed(by: disposeBag)
    }

    private func setButtonStyle(_ button: NSButton) {
        button.bezelStyle = .accessoryBar
        button.contentTintColor = .labelColor
        button.refusesFirstResponder = true
        button.setContentCompressionResistancePriority(.required, for: .vertical)
    }

    private func addAttachments() {
        guard !viewModel.attachments.isEmpty else { return }
        detailsStackView.addArrangedSubview(makeLine())

        let formatter = ByteCountFormatter()

        for attachment in viewModel.attachments.sorted(by: \.fileName) {
            let button = CursorButton(cursor: .pointingHand)
            button.refusesFirstResponder = true
            button.imagePosition = .imageLeading
            button.showsBorderOnlyWhileMouseInside = true
            button.bezelStyle = .accessoryBar
            button.contentTintColor = .labelColor
            button.lineBreakMode = .byWordWrapping
            button.alignment = .left
            button.isBordered = false

            button.attributedTitle = .init(
                string: attachment.fileName,
                attributes: [
                    .font: NSFont.small,
                    .baselineOffset: 1
                ]
            )

            button.rx.tap.map(attachment)
                .bind(to: viewModel.openAttachment)
                .disposed(by: disposeBag)

            button.setContentCompressionResistancePriority(.required, for: .vertical)
            button.setContentHuggingPriority(.fittingSizeCompression, for: .horizontal)

            let icon = NSImageView(image: Icons.Event.attachment.with(scale: .small))
            icon.contentTintColor = .secondaryLabelColor

            icon.setContentCompressionResistancePriority(.required, for: .horizontal)
            icon.setContentHuggingPriority(.required, for: .horizontal)

            let stack = NSStackView(views: [icon, button]).with(alignment: .centerY)

            if let fileSize = attachment.fileSize?.int64Value {
                let sizeLabel = Label(
                    text: formatter.string(fromByteCount: fileSize),
                    font: .xsmall
                )
                sizeLabel.textColor = .secondaryLabelColor
                sizeLabel.setContentHuggingPriority(.required, for: .horizontal)
                sizeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
                stack.addArrangedSubview(sizeLabel)
            }

            detailsStackView.addArrangedSubview(stack)
        }
    }

    private func addOpenButton() {

        openButton.title = Strings.Event.Action.open

        setButtonStyle(openButton)

        footerStackView.addArrangedSubview(openButton)
    }

    private func addSkipButton() {

        skipButton.title = Strings.Event.Action.skip
        skipButton.image = Icons.Event.skip.with(scale: .small)
        skipButton.imagePosition = .imageTrailing

        setButtonStyle(skipButton)

        footerStackView.addArrangedSubview(.spacer)
        footerStackView.addArrangedSubview(skipButton)
    }

    private func addReminderOptionsButton() {

        optionsButton.title = Strings.Reminder.Options.button
        optionsButton.image = Icons.EventDetails.optionsArrow.with(scale: .small)
        optionsButton.imagePosition = .imageTrailing

        addOptionsButton()
    }

    private func addEventStatusButton(icon: NSImage, color: NSColor, title: String) {

        optionsButton.image = icon.with(color: color)
        optionsButton.title = title
        optionsButton.imagePosition = .imageLeading
        optionsButton.showsBorderOnlyWhileMouseInside = true

        addOptionsButton()
    }

    private func addOptionsButton() {

        setButtonStyle(optionsButton)

        footerStackView.addArrangedSubview(
            .spacer.with { $0.width(equalTo: 999, priority: .fittingSizeCompression) }
        )
        footerStackView.addArrangedSubview(optionsButton)
    }

    private func addFooter() {

        detailsStackView.addArrangedSubview(makeLine())

        if footerStackView.arrangedSubviews.count == 1 {
            footerStackView.insertArrangedSubview(.spacer, at: 0)
        }

        footerStackView.spacing = 4
        footerStackView.alignment = .centerY
        footerStackView.edgeInsets = .init(horizontal: 12)
        footerStackView.setHuggingPriority(.defaultHigh, for: .vertical)

        contentStackView.addArrangedSubview(footerStackView)
    }

    private func setUpLabels() {

        for label in  [titleLabel, urlLabel, locationLabel, durationLabel] {
            label.textColor = .labelColor
            label.lineBreakMode = .byWordWrapping
            label.isSelectable = true
            label.setContentHuggingPriority(.required, for: .vertical)
            label.setContentCompressionResistancePriority(.required, for: .vertical)
        }

        titleLabel.forceVibrancy = false
        titleLabel.textColor = .headerTextColor
        titleLabel.font = .header

        locationLabel.font = .small
        urlLabel.font = .small
        durationLabel.font = .default

        for textView in [notesTextView, meetingInfoTextView] {
            textView.textColor = .labelColor
            textView.isSelectable = true
            textView.drawsBackground = false
            textView.isAutomaticLinkDetectionEnabled = true
            textView.textContainer?.lineFragmentPadding = .zero
        }
    }

    private func addInformation() {

        let titleStack = NSStackView(views: [titleLabel, linkBtn]).with(alignment: .firstBaseline)
        titleStack.setHuggingPriority(.required, for: .vertical)

        if !viewModel.title.isEmpty {
            titleLabel.stringValue = viewModel.title
            detailsStackView.addArrangedSubview(titleStack)
        }

        if !viewModel.url.isEmpty {
            urlLabel.stringValue = viewModel.url

            let urlStackView = NSStackView(views: [copyLinkBtn, urlLabel, browserPicker])
            urlStackView.edgeInsets = .init(left: 2)
            urlStackView.setHuggingPriority(.required, for: .vertical)

            detailsStackView.addArrangedSubview(makeLine())
            detailsStackView.addArrangedSubview(urlStackView)

            if viewModel.canShowThumbnail {
                addThumbnail()
            }
        }

        if !viewModel.location.isEmpty {
            locationLabel.stringValue = viewModel.location
            detailsStackView.addArrangedSubview(makeLine())

            if viewModel.canShowMap {
                let weatherContainer = NSView().with(size: CGSize(width: 30, height: 26))

                let locationStack = NSStackView(.horizontal).with(alignment: .centerY)
                locationStack.setHuggingPriority(.defaultHigh, for: .vertical)
                locationStack.addArrangedSubview(locationLabel)
                locationStack.addArrangedSubview(weatherContainer)

                detailsStackView.addArrangedSubview(locationStack)

                let mapIndex = detailsStackView.arrangedSubviews.count
                addLocationMap(at: mapIndex)
                addLocationWeather(in: weatherContainer)
            } else {
                detailsStackView.addArrangedSubview(locationLabel)
            }
        }

        if !viewModel.duration.isEmpty {
            durationLabel.stringValue = viewModel.duration
            detailsStackView.addArrangedSubview(makeLine())
            detailsStackView.addArrangedSubview(durationLabel)
        }
    }

    private enum Thumbnail {
        static let corner = Constants.Embedded.cornerRadius
        static let height = Constants.Embedded.height
    }

    private func addThumbnail() {
        let imageBtn = ImageButton()
        imageBtn.imageScaling = .scaleProportionallyDown
        imageBtn.bezelStyle = .flexiblePush
        imageBtn.wantsLayer = true
        imageBtn.layer?.cornerRadius = Thumbnail.corner
        imageBtn.height(lessThanOrEqualTo: Thumbnail.height)

        let imageContainer = NSStackView(views: [imageBtn])
        imageContainer.setHuggingPriority(.fittingSizeCompression, for: .horizontal)
        imageContainer.setHuggingPriority(.required, for: .vertical)
        imageContainer.alignment = .centerX
        imageContainer.isHidden = true

        imageBtn.rx.tap
            .bind(to: viewModel.linkTapped)
            .disposed(by: disposeBag)

        detailsStackView.addArrangedSubview(imageContainer)

        viewModel.fetchThumbnail()
            .observe(on: MainScheduler.instance)
            .subscribe(onSuccess: { [weak imageBtn, weak imageContainer] image in
                guard let imageBtn, let imageContainer else { return }

                imageBtn.image = image
                imageContainer.isHidden = false
                imageBtn.height(
                    equalTo: imageBtn.widthAnchor,
                    multiplier: image.size.height / image.size.width
                )
            })
            .disposed(by: disposeBag)
    }

    private enum Map {
        static let corner = Constants.Embedded.cornerRadius
        static let height = Constants.Embedded.height
        static let distance: CLLocationDistance = 1000

        static func region(for center: Coordinates) -> MKCoordinateRegion {
            .init(center: .init(center), latitudinalMeters: distance, longitudinalMeters: distance)
        }
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {

        var symbolConfig = NSImage.SymbolConfiguration(scale: .large).applying(.preferringMulticolor())

        if #available(macOS 26.0, *) {
            symbolConfig = symbolConfig.applying(.init(colorRenderingMode: .gradient))
        }

        let pin = MKAnnotationView(annotation: annotation, reuseIdentifier: nil)
        pin.image = NSImage(systemName: "mappin.circle.fill").withSymbolConfiguration(symbolConfig)
        pin.frame.size = .init(width: 30, height: 30)
        return pin
    }

    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard let annotation = view.annotation else { return }
        mapView.deselectAnnotation(annotation, animated: false)
        mapView.setCenter(annotation.coordinate, animated: true)
    }

    private var isMapVisible = false

    func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool) {
        guard !isMapVisible else { return }
        isMapVisible = true

        mapView.animator().alphaValue = 1
        mapView.isScrollEnabled = true

        let annotation = MKPointAnnotation()
        annotation.coordinate = mapView.region.center
        mapView.addAnnotation(annotation)
    }

    private func addLocationMap(at index: Int) {

        viewModel.coordinates
            .observe(on: MainScheduler.instance)
            .subscribe(onSuccess: { [weak self] coordinates in
                guard let self else { return }

                let mapView = MKMapView()
                mapView.delegate = self
                mapView.height(equalTo: Map.height)
                mapView.layer?.cornerRadius = Map.corner
                mapView.region = Map.region(for: coordinates)
                mapView.alphaValue = 0.01
                mapView.isScrollEnabled = false

                detailsStackView.insertArrangedSubview(mapView, at: index)

                addMapButton(in: mapView, for: coordinates)
            })
            .disposed(by: disposeBag)
    }

    func addMapButton(in mapView: MKMapView, for coordinates: Coordinates) {

        let mapButton = ImageButton(image: Icons.EventDetails.map)
        mapView.addSubview(mapButton)

        mapButton.size(equalTo: 26)
        mapButton.bottom(equalTo: mapView, constant: -2)
        mapButton.trailing(equalTo: mapView, constant: -2)

        mapButton.rx.tap
            .map(coordinates)
            .bind(to: viewModel.openMaps)
            .disposed(by: disposeBag)
    }

    private func addLocationWeather(in weatherContainer: NSView) {

        viewModel.weather
            .observe(on: MainScheduler.instance)
            .subscribe(onSuccess: { [weak weatherContainer] weather, isAllDay in
                guard let weatherContainer, let firstHour = weather.hours.first else { return }

                let temperatures = isAllDay ? [weather.day.lowTemperature, weather.day.highTemperature] : [firstHour.temperature]
                let symbolName = isAllDay ? weather.day.symbolName : firstHour.symbolName

                guard
                    let icon = NSImage(systemSymbolName: symbolName).flatMap({
                        $0.withSymbolConfiguration(.preferringHierarchical())
                    })
                else { return }

                let temps = temperatures.map {
                    $0.formatted(
                        .measurement(usage: .weather, hidesScaleName: true, numberFormatStyle: .number.precision(.fractionLength(0)))
                    )
                }

                let weatherStack = NSStackView(.vertical).with(spacing: 6)
                weatherStack.addArrangedSubview(NSImageView(image: icon).with(color: .labelColor))
                weatherStack.addArrangedSubview(Label(text: temps.joined(separator: " "), font: .systemFont(ofSize: temps.count > 1 ? 10 : 12), align: .center))

                weatherContainer.addSubview(weatherStack)
                weatherStack.center(in: weatherContainer)
            })
            .disposed(by: disposeBag)
    }

    private func addNotes() {
        addNotes(from: viewModel.notes, to: notesTextView, font: .scaled(.default))
        addNotes(from: viewModel.meetingInfo, to: meetingInfoTextView, font: .scaled(.small), scrollView: meetingInfoScrollView)

        meetingInfoScrollViewHeightConstraint.isActive = !(viewModel.notes?.isEmpty ?? true)
    }

    private func addNotes(from notes: String?, to textView: NSTextView, font: NSFont, scrollView: NSScrollView? = nil) {
        guard let notes, !notes.isEmpty else { return }

        if ["<", ">"].allSatisfy(notes.contains), let html = notes.html(font: font, color: .labelColor) {
            textView.textStorage?.setAttributedString(html)
        } else {
            textView.font = font
            textView.string = notes
        }
        textView.checkTextInDocument(nil)
        textView.isEditable = false // has to be after check text
        textView.delegate = self

        detailsStackView.addArrangedSubview(makeLine())
        if let scrollView {
            detailsStackView.addArrangedSubview(scrollView)
        } else {
            detailsStackView.addArrangedSubview(textView)
        }
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        notesHeightConstraint.constant = notesTextView.contentSize.height
        meetingInfoHeightConstraint.constant = meetingInfoTextView.contentSize.height

        notesTextView.scrollTop()
        meetingInfoTextView.scrollTop()
        participantsStackView.scrollTop()
    }

    override func viewWillAppear() {
        super.viewWillAppear()

        notesTextView.hideVerticalScroller()
        meetingInfoTextView.hideVerticalScroller()
        participantsStackView.hideVerticalScroller()
    }

    override func viewDidAppear() {
        super.viewDidAppear()

        notesTextView.showVerticalScroller()
        meetingInfoTextView.showVerticalScroller()
        participantsStackView.showVerticalScroller()
    }

    private func addParticipants() {

        guard !viewModel.participants.isEmpty else { return }

        for participant in viewModel.participants {

            let status = NSImageView()
            status.setContentCompressionResistancePriority(.required, for: .horizontal)

            var info: String = participant.name

            if participant.isOrganizer {
                info += " (\(Strings.Event.Details.Participant.organizer))"
            }

            if participant.isCurrentUser {
                info += " (\(Strings.Event.Details.Participant.me))"
            }

            let label = Label(text: info, font: .small)
            label.lineBreakMode = .byTruncatingMiddle
            label.isSelectable = true
            label.setContentCompressionResistancePriority(.required, for: .vertical)

            switch participant.status {
            case .accepted:
                status.image = Icons.EventStatus.accepted
                status.contentTintColor = .systemGreen

            case .maybe:
                status.image = Icons.EventStatus.maybe
                status.contentTintColor = .systemOrange

            case .declined:
                status.image = Icons.EventStatus.declined
                status.contentTintColor = .systemRed

            case .pending, .unknown:
                status.image = Icons.EventStatus.pending
                status.contentTintColor = .systemGray
            }

            let stack = NSStackView(views: [status, label])
            stack.setHuggingPriority(.required, for: .vertical)

            participantsStackView.addArrangedSubview(stack)
        }

        participantsStackView.edgeInsets = .init(vertical: 8)

        let scrollView = NSScrollView()
        let line = makeLine()
        detailsStackView.addArrangedSubview(line)
        detailsStackView.addArrangedSubview(scrollView)
        detailsStackView.setCustomSpacing(0, after: line)
        detailsStackView.setCustomSpacing(0, after: scrollView)

        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        scrollView.drawsBackground = false
        scrollView.documentView = participantsStackView.forAutoLayout()
        scrollView.contentView.edges(equalTo: scrollView)
        scrollView.contentView.top(equalTo: participantsStackView)
        scrollView.contentView.leading(equalTo: participantsStackView)
        scrollView.contentView.trailing(equalTo: participantsStackView, constant: 12)
        scrollView.contentView.height(equalTo: participantsStackView, priority: .defaultHigh)
        scrollView.contentView.height(lessThanOrEqualTo: 222)

        participantsStackView.setHuggingPriority(.required, for: .vertical)
    }

    private func setUpBindings() {

        let popoverView = view.rx.observe(\.superview)
            .compactMap { $0 as? NSVisualEffectView }
            .take(1)

        Observable.combineLatest(
            popoverView, viewModel.settings.popoverMaterial
        )
        .bind { $0.material = $1 }
        .disposed(by: disposeBag)

        viewModel.close
            .observe(on: MainScheduler.instance)
            .subscribe(
                onCompleted: { [weak self] in
                    self?.view.window?.performClose(nil)
                },
                onError: { error in
                    NSAlert(error: error).runModal()
                }
            )
            .disposed(by: disposeBag)
    }

    func popoverDidShow() {

        viewModel.isShowingObserver.onNext(true)
    }

    func popoverDidClose() {

        viewModel.isShowingObserver.onNext(false)
    }

    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {

        Popover.closeAll()
        return false
    }

    private func makeLine() -> NSView {

        let line = NSView.spacer(height: 1)
        line.wantsLayer = true

        line.rx.updateLayer
            .map { NSColor.tertiaryLabelColor.effectiveCGColor }
            .bind(to: line.layer!.rx.backgroundColor)
            .disposed(by: disposeBag)

        return line
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}


private extension NSFont {

    static let `default` = systemFont(ofSize: 13)
    static let header = systemFont(ofSize: 16)
    static let small = systemFont(ofSize: 12)
    static let xsmall = systemFont(ofSize: 10)

    static func scaled(_ font: NSFont) -> NSFont {
        font.resized(to: font.pointSize * Scaling.current)
    }
}

private enum Constants {

    enum Embedded {
        static let cornerRadius: CGFloat = 6
        static let height: CGFloat = 150
    }
}
