import SwiftUI

/// One bone, muscle or organ on the whole screen. Choosing a part moves in on it and says what to remember.
struct PlaceCloseUp: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let spot: RegionMap.Spot
    let detail: PlaceDetail
    @State private var chosen: Int?

    init(spot: RegionMap.Spot, detail: PlaceDetail, chosen: Int? = nil) {
        self.spot = spot
        self.detail = detail
        _chosen = State(initialValue: chosen)
    }

    var body: some View {
        GeometryReader { geometry in
            let isWide = geometry.size.width > geometry.size.height
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 12))

            layout {
                if !isWide { header }
                picture
                VStack(spacing: 24) {
                    if isWide { header }
                    parts(columns: isWide ? 1 : 2)
                }
                .frame(maxWidth: isWide ? 360 : .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(Theme.bone)
        .padding(16)
        .background(Theme.stage.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: chosen)
    }

    /// The name of the place, or of the chosen part with its note. As tall as the longest, so the picture holds still.
    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                title(spot.name, spot.nameEn, note: nil)
                    .opacity(chosen == nil ? 1 : 0)
                    .accessibilityHidden(chosen != nil)
                ForEach(detail.parts.indices, id: \.self) { index in
                    let part = detail.parts[index]

                    title(part.name, part.nameEn, note: part.note)
                        .opacity(chosen == index ? 1 : 0)
                        .accessibilityHidden(chosen != index)
                }
            }
            .transaction { $0.animation = nil }
            KnownButton(isOn: store.known.contains(spot.id)) { store.toggleKnown(spot) }
            Button { dismiss() } label: {
                Label("닫기", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .font(.title3.weight(.bold))
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private func title(_ name: String, _ original: String, note: String?) -> some View {
        let term = order.pair(name, original)

        return VStack(alignment: .leading, spacing: 2) {
            Text(term.first)
                .font(.title2.weight(.heavy))
            if let second = term.second {
                Text(second)
                    .font(.body.weight(.medium))
                    .opacity(0.8)
            }
            if let note {
                Text(note)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.pin)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var picture: some View {
        GeometryReader { geometry in
            let space = DrawingSpace(focus: focus, size: geometry.size)
            let frame = detail.frame
            let origin = space.point(frame.origin)

            ZStack(alignment: .topLeading) {
                if let image = UIImage(named: "detail_\(spot.id).heic") {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: frame.width * space.scale, height: frame.height * space.scale)
                        .offset(x: origin.x, y: origin.y)
                }
                ForEach(detail.parts.indices, id: \.self) { index in
                    Button { choose(index) } label: {
                        StepMark(number: index + 1)
                            .opacity(chosen == nil || chosen == index ? 1 : 0.5)
                    }
                    .buttonStyle(.plain)
                    .position(space.point(detail.parts[index].point))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.smooth(duration: 0.6)) { chosen = nil } }
        .accessibilityHidden(true)
    }

    /// The whole picture, or the chosen part at two and a half times its size.
    private var focus: CGRect {
        guard let chosen else { return detail.frame }
        let size = CGSize(width: detail.frame.width / 2.5, height: detail.frame.height / 2.5)
        let point = detail.parts[chosen].point
        return CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height)
    }

    private func choose(_ index: Int) {
        withAnimation(.smooth(duration: 0.6)) { chosen = chosen == index ? nil : index }
    }

    private func parts(columns: Int) -> some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Array(stride(from: 0, to: detail.parts.count, by: columns)), id: \.self) { start in
                GridRow {
                    ForEach(start..<min(start + columns, detail.parts.count), id: \.self) { index in
                        let isOn = chosen == index

                        Button { choose(index) } label: {
                            HStack(spacing: 8) {
                                StepMark(number: index + 1)
                                    .accessibilityHidden(true)
                                Text(order.shortName(detail.parts[index].name, detail.parts[index].nameEn))
                                    .font(.body.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.75)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Color.white.opacity(isOn ? 0.22 : 0.1), in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? Theme.pin : .clear, lineWidth: 2.5))
                            .contentShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isOn ? [.isSelected] : [])
                    }
                }
            }
        }
    }
}
