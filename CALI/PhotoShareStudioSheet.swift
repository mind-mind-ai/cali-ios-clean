import SwiftUI
import UIKit

// MARK: - Social Share Studio for Progress Photos (Story 9:16, Post 1:1, Original)

enum SocialShareFormat: String, CaseIterable, Identifiable {
    case story = "Story 9:16"
    case square = "Post 1:1"
    case original = "Alkuperäinen"

    var id: String { rawValue }
}

enum SocialShareBackdrop: String, CaseIterable, Identifiable {
    case oledBlack = "OLED Musta"
    case darkCard = "Tumma kehys"
    case fillCrop = "Täytä ruutu"

    var id: String { rawValue }
}

struct PhotoShareStudioSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var lang = LanguageManager.shared
    let photo: PhotoEntry

    @State private var sourceImage: UIImage?
    @State private var format: SocialShareFormat = .story
    @State private var backdrop: SocialShareBackdrop = .oledBlack
    @State private var showBrandBadge: Bool = true
    @State private var showDateAndTag: Bool = true
    @State private var customCaption: String = ""
    @State private var renderedImage: UIImage?
    @State private var showShareSheet: Bool = false
    @State private var saveStatus: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Live preview
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(CaliTheme.card)
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))

                        if let img = renderedImage ?? sourceImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .padding(10)
                        } else {
                            ProgressView()
                                .tint(CaliTheme.gold)
                        }
                    }
                    .frame(maxHeight: 360)

                    // Format picker (Story 9:16, Post 1:1, Original)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lang.t("MUOTO"))
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        Picker(lang.t("Muoto"), selection: $format) {
                            ForEach(SocialShareFormat.allCases) { f in
                                Text(lang.t(f.rawValue)).tag(f)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Backdrop style picker
                    if format != .original {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(lang.t("ASETTELU"))
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(CaliTheme.fgDim)

                            Picker(lang.t("Asettelu"), selection: $backdrop) {
                                ForEach(SocialShareBackdrop.allCases) { b in
                                    Text(lang.t(b.rawValue)).tag(b)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }

                    // Overlay tools
                    VStack(spacing: 10) {
                        Toggle(lang.t("CALI-leima"), isOn: $showBrandBadge)
                            .tint(CaliTheme.gold)
                        Toggle(lang.t("Päivämäärä & kategoria"), isOn: $showDateAndTag)
                            .tint(CaliTheme.gold)

                        TextField(lang.t("Oma teksti kuvaan (valinnainen)"), text: $customCaption)
                            .font(.subheadline)
                            .foregroundStyle(CaliTheme.fgStrong)
                            .padding(10)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .padding(14)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))

                    // Share & Save buttons
                    HStack(spacing: 10) {
                        Button {
                            renderPreview()
                            if renderedImage != nil {
                                showShareSheet = true
                            }
                        } label: {
                            Label(lang.t("Jaa someen…"), systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CaliTheme.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(sourceImage == nil)

                        Button {
                            renderPreview()
                            if let img = renderedImage {
                                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                saveStatus = lang.t("Tallennettu Kuvat-kirjastoon!")
                            }
                        } label: {
                            Label(lang.t("Tallenna"), systemImage: "arrow.down.to.line")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgStrong)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(sourceImage == nil)
                    }

                    if !saveStatus.isEmpty {
                        Text(saveStatus)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.doneCircle)
                    }

                    Text(lang.t("Toimii suoraan Instagram Storiesissa, Snapchatissa, WhatsAppissa, TikTokissa ja muissa sovelluksissa."))
                        .font(.caption2)
                        .foregroundStyle(CaliTheme.fgDim)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .background(CaliTheme.bg.ignoresSafeArea())
            .navigationTitle(lang.t("Jaa kuva"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.t("Sulje")) { dismiss() }
                }
            }
            .onAppear {
                customCaption = photo.note
                loadSourceImage()
            }
            .onChange(of: format) { _, _ in renderPreview() }
            .onChange(of: backdrop) { _, _ in renderPreview() }
            .onChange(of: showBrandBadge) { _, _ in renderPreview() }
            .onChange(of: showDateAndTag) { _, _ in renderPreview() }
            .onChange(of: customCaption) { _, _ in renderPreview() }
            .sheet(isPresented: $showShareSheet) {
                if let img = renderedImage {
                    ActivityShareSheet(items: [img])
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func loadSourceImage() {
        sourceImage = store.loadPhotoImage(id: photo.id)
        renderPreview()
    }

    private func renderPreview() {
        guard let src = sourceImage else { return }

        let canvasSize: CGSize
        switch format {
        case .story:
            canvasSize = CGSize(width: 1080, height: 1920)
        case .square:
            canvasSize = CGSize(width: 1080, height: 1080)
        case .original:
            let maxSide: CGFloat = 1440
            let scale = min(1.0, maxSide / max(src.size.width, src.size.height))
            canvasSize = CGSize(width: max(1, src.size.width * scale), height: max(1, src.size.height * scale))
        }

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: canvasSize, format: rendererFormat)

        renderedImage = renderer.image { ctx in
            let cg = ctx.cgContext

            // Background
            let bgColor: UIColor = (backdrop == .darkCard) ? UIColor(red: 0.06, green: 0.06, blue: 0.08, alpha: 1) : .black
            bgColor.setFill()
            cg.fill(CGRect(origin: .zero, size: canvasSize))

            // Draw photo
            let drawRect: CGRect
            if format == .original {
                drawRect = CGRect(origin: .zero, size: canvasSize)
            } else if backdrop == .fillCrop {
                let scale = max(canvasSize.width / src.size.width, canvasSize.height / src.size.height)
                let w = src.size.width * scale
                let h = src.size.height * scale
                drawRect = CGRect(x: (canvasSize.width - w) / 2, y: (canvasSize.height - h) / 2, width: w, height: h)
            } else {
                let padX: CGFloat = 56
                let padTop: CGFloat = format == .story ? 180 : 110
                let padBottom: CGFloat = format == .story ? 260 : 160
                let availW = canvasSize.width - padX * 2
                let availH = canvasSize.height - padTop - padBottom
                let scale = min(availW / src.size.width, availH / src.size.height)
                let w = src.size.width * scale
                let h = src.size.height * scale
                drawRect = CGRect(
                    x: (canvasSize.width - w) / 2,
                    y: padTop + (availH - h) / 2,
                    width: w,
                    height: h
                )
            }

            if format != .original && backdrop != .fillCrop {
                cg.saveGState()
                let clipPath = UIBezierPath(roundedRect: drawRect, cornerRadius: 36)
                clipPath.addClip()
                src.draw(in: drawRect)
                cg.restoreGState()

                UIColor(white: 1.0, alpha: 0.14).setStroke()
                clipPath.lineWidth = 2.5
                clipPath.stroke()
            } else {
                src.draw(in: drawRect)
            }

            // Brand badge (top-left)
            if showBrandBadge {
                let badgeRect = CGRect(x: 56, y: format == .story ? 74 : 36, width: 168, height: 58)
                let badgePath = UIBezierPath(roundedRect: badgeRect, cornerRadius: 29)
                UIColor(white: 0.0, alpha: 0.72).setFill()
                badgePath.fill()
                UIColor(red: 0.88, green: 0.72, blue: 0.36, alpha: 0.65).setStroke()
                badgePath.lineWidth = 2
                badgePath.stroke()

                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 28, weight: .heavy),
                    .foregroundColor: UIColor(red: 0.92, green: 0.78, blue: 0.44, alpha: 1)
                ]
                let text = NSAttributedString(string: "CALI", attributes: attrs)
                let sz = text.size()
                text.draw(at: CGPoint(x: badgeRect.midX - sz.width / 2, y: badgeRect.midY - sz.height / 2))
            }

            // Date + Tag + Caption footer
            let trimmedCaption = customCaption.trimmingCharacters(in: .whitespacesAndNewlines)
            if showDateAndTag || !trimmedCaption.isEmpty {
                let footerH: CGFloat = (!trimmedCaption.isEmpty && showDateAndTag) ? 148 : 96
                let footerRect = CGRect(x: 56, y: canvasSize.height - footerH - 56, width: canvasSize.width - 112, height: footerH)
                let footerPath = UIBezierPath(roundedRect: footerRect, cornerRadius: 26)
                UIColor(white: 0.0, alpha: 0.74).setFill()
                footerPath.fill()
                UIColor(white: 1.0, alpha: 0.14).setStroke()
                footerPath.lineWidth = 1.5
                footerPath.stroke()

                var curY = footerRect.minY + 22
                if showDateAndTag {
                    let meta = "\(CaliDate.formatFi(photo.date))  •  \(photo.tag.uppercased())"
                    let metaAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                        .foregroundColor: UIColor(red: 0.88, green: 0.72, blue: 0.36, alpha: 1)
                    ]
                    NSAttributedString(string: meta, attributes: metaAttrs).draw(at: CGPoint(x: footerRect.minX + 28, y: curY))
                    curY += 40
                }
                if !trimmedCaption.isEmpty {
                    let capAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 30, weight: .semibold),
                        .foregroundColor: UIColor(white: 0.94, alpha: 1)
                    ]
                    let capRect = CGRect(x: footerRect.minX + 28, y: curY, width: footerRect.width - 56, height: 64)
                    NSString(string: trimmedCaption).draw(in: capRect, withAttributes: capAttrs)
                }
            }
        }
    }
}
