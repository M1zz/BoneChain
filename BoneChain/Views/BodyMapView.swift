import SwiftUI

extension BodyRegion {
    /// The part of the skeleton drawing to enlarge for this region, in the drawing's own coordinates.
    var zoomRect: CGRect {
        switch self {
        case .head: return CGRect(x: 104, y: 8, width: 112, height: 142)
        case .chest: return CGRect(x: 86, y: 138, width: 148, height: 162)
        case .abdomen: return CGRect(x: 86, y: 232, width: 148, height: 146)
        case .pelvis: return CGRect(x: 86, y: 334, width: 148, height: 102)
        case .arm: return CGRect(x: 198, y: 138, width: 104, height: 284)
        case .leg: return CGRect(x: 84, y: 386, width: 152, height: 254)
        }
    }

    /// What this region's image covers of the drawing. Made by docs/skeleton/skeleton.py.
    var artRect: CGRect {
        switch self {
        case .head: return CGRect(x: 112, y: 8, width: 96, height: 142)
        case .chest: return CGRect(x: 84, y: 136, width: 152, height: 168)
        case .abdomen: return CGRect(x: 120, y: 270, width: 80, height: 88)
        case .pelvis: return CGRect(x: 92, y: 332, width: 136, height: 104)
        case .arm: return CGRect(x: 18, y: 136, width: 284, height: 288)
        case .leg: return CGRect(x: 84, y: 384, width: 152, height: 256)
        }
    }

    /// Where the line from the region's name ends, on the side the names are on. From head to foot these follow
    /// the order of the names, so the lines never cross.
    var labelPoint: CGPoint {
        switch self {
        case .head: return CGPoint(x: 196, y: 56)
        case .chest: return CGPoint(x: 205, y: 190)
        case .arm: return CGPoint(x: 247, y: 256)
        case .abdomen: return CGPoint(x: 178, y: 300)
        case .pelvis: return CGPoint(x: 212, y: 366)
        case .leg: return CGPoint(x: 205, y: 500)
        }
    }

    /// Tap areas in the drawing's own coordinates.
    var hitRects: [CGRect] {
        switch self {
        case .head: return [CGRect(x: 110, y: 8, width: 100, height: 140)]
        case .chest: return [CGRect(x: 92, y: 148, width: 136, height: 140)]
        case .abdomen: return [CGRect(x: 104, y: 288, width: 112, height: 62)]
        case .pelvis: return [CGRect(x: 92, y: 350, width: 136, height: 78)]
        case .arm: return [CGRect(x: 24, y: 150, width: 66, height: 265), CGRect(x: 230, y: 150, width: 66, height: 265)]
        case .leg: return [CGRect(x: 88, y: 430, width: 144, height: 200)]
        }
    }
}

/// Turns the drawing's own coordinates into a view's, with `focus` centred and as large as it fits.
struct DrawingSpace {
    let scale: CGFloat
    let shift: CGSize

    init(focus: CGRect, size: CGSize) {
        scale = min(size.width / focus.width, size.height / focus.height)
        shift = CGSize(width: (size.width - focus.width * scale) / 2 - focus.minX * scale,
                       height: (size.height - focus.height * scale) / 2 - focus.minY * scale)
    }

    func point(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * scale + shift.width, y: point.y * scale + shift.height)
    }
}

/// The skeleton drawing, scaled so that `focus` fills the view. Everything is in the drawing's own coordinates.
struct SkeletonView: View {
    /// The whole skeleton without the empty margins of the artwork.
    static let whole = CGRect(x: 18, y: 4, width: 284, height: 636)
    /// Back to front: the shoulder blades lie behind the ribs, the thigh bones in front of the hips.
    private static let layers: [BodyRegion] = [.arm, .chest, .abdomen, .pelvis, .leg, .head]

    var focus = SkeletonView.whole
    /// The region drawn at full strength. `nil` draws every region the same.
    var lit: BodyRegion?
    /// Draws every bone faintly, so what lies under them stands out.
    var isFaint = false
    /// A spot to mark, such as the bone a chain hangs on.
    var pin: CGPoint?
    var onTap: ((BodyRegion) -> Void)?

    var body: some View {
        GeometryReader { geometry in
            let space = DrawingSpace(focus: focus, size: geometry.size)
            let scale = space.scale
            let shift = space.shift

            ZStack(alignment: .topLeading) {
                ForEach(Self.layers) { region in
                    let art = region.artRect

                    Image(region.imageName)
                        .resizable()
                        .opacity(isLit(region) ? 1 : 0.35)
                        .frame(width: art.width * scale, height: art.height * scale)
                        .offset(x: art.minX * scale + shift.width, y: art.minY * scale + shift.height)
                        .allowsHitTesting(false)
                }
                if let onTap {
                    ForEach(BodyRegion.allCases) { region in
                        let rects = region.hitRects
                        ForEach(rects.indices, id: \.self) { index in
                            Color.clear
                                .contentShape(Rectangle())
                                .frame(width: rects[index].width * scale, height: rects[index].height * scale)
                                .offset(x: rects[index].minX * scale + shift.width, y: rects[index].minY * scale + shift.height)
                                .onTapGesture { onTap(region) }
                        }
                    }
                }
                if let pin {
                    // Smaller on a thumbnail, so it does not hide the bone it points at.
                    let size = min(34, min(geometry.size.width, geometry.size.height) * 0.3)

                    PinMark(size: size)
                        .offset(x: pin.x * scale + shift.width - size / 2,
                                y: pin.y * scale + shift.height - size / 2)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .clipped()
        }
        .accessibilityHidden(true)
    }

    /// The lower ribs cover the organs of the abdomen and the thigh bones sit in the hips, so they light up together.
    private func isLit(_ region: BodyRegion) -> Bool {
        if isFaint { return false }
        return lit == nil || region == lit || (lit == .abdomen && region == .chest) || (lit == .pelvis && region == .leg)
    }
}

/// A ring that pulses once where the bone is.
struct PinMark: View {
    let size: CGFloat
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.pin, lineWidth: size * 0.09)
                // Scoped to the ring: a plain `withAnimation` would also catch the screen's layout and keep it moving.
                .animation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) { ring in
                    ring
                        .scaleEffect(isPulsing ? 1.9 : 1)
                        .opacity(isPulsing ? 0 : 0.9)
                }
            Circle()
                .fill(Theme.pin)
                .stroke(Color.white, lineWidth: size * 0.09)
                .padding(size * 0.2)
        }
        .frame(width: size, height: size)
        .onAppear { isPulsing = true }
    }
}

/// Where the body and each region's name are on screen.
private struct MapFrames: PreferenceKey {
    static let body = "body"
    static let defaultValue: [String: Anchor<CGRect>] = [:]

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// A line from a region's name to a dot on the body.
private struct NameLine: View {
    let from: CGPoint
    let to: CGPoint

    var body: some View {
        let line = Path { path in
            path.move(to: from)
            path.addLine(to: to)
        }

        ZStack {
            // The dark edge keeps the line readable over bone and muscle.
            line.stroke(Theme.stage.opacity(0.7), lineWidth: 5)
            line.stroke(Theme.pin, lineWidth: 2)
            Circle()
                .fill(Theme.pin)
                .stroke(.white, lineWidth: 1.5)
                .frame(width: 10, height: 10)
                .position(to)
        }
    }
}

/// The organs in the trunk and the muscles of one side, laid over the whole skeleton. The other side stays bare bone.
private struct Anatomy: View {
    @Environment(Store.self) private var store

    /// Back to front.
    private static let organs = ["brain", "kidneys", "pancreas", "spleen", "lungs", "heart", "liver", "gallbladder", "bladder"]
    private static let legMuscles = ["gluteus_medius", "quadriceps", "calf", "tibialis", "foot_intrinsic"]
    /// Drawn on the other arm, so they are flipped to the side the leg muscles are on.
    private static let armMuscles = ["triceps", "deltoid", "forearm_flexors", "thenar"]

    var body: some View {
        GeometryReader { geometry in
            let space = DrawingSpace(focus: SkeletonView.whole, size: geometry.size)

            ZStack(alignment: .topLeading) {
                ForEach(Self.organs + Self.legMuscles, id: \.self) { art($0, in: space) }
                ForEach(Self.armMuscles, id: \.self) { art($0, in: space, isFlipped: true) }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func art(_ name: String, in space: DrawingSpace, isFlipped: Bool = false) -> some View {
        if let rect = store.artRects[name], let image = UIImage(named: "art_" + name) {
            // The drawing is 320 wide, with the spine in the middle.
            let origin = space.point(CGPoint(x: isFlipped ? 320 - rect.maxX : rect.minX, y: rect.minY))

            Image(uiImage: image)
                .resizable()
                .scaleEffect(x: isFlipped ? -1 : 1)
                .frame(width: rect.width * space.scale, height: rect.height * space.scale)
                .offset(x: origin.x, y: origin.y)
        }
    }
}

/// The whole body with the region names beside it. Tapping a region or its name opens it.
struct BodyMapView: View {
    @Environment(Store.self) private var store
    let open: (BodyRegion) -> Void

    private static let labelWidth: CGFloat = 104
    /// Names from head to foot, the order they are listed in beside the drawing.
    private static let order: [BodyRegion] = [.head, .chest, .arm, .abdomen, .pelvis, .leg]

    var body: some View {
        HStack(spacing: 12) {
            SkeletonView(onTap: open)
                .overlay { Anatomy().allowsHitTesting(false) }
                .anchorPreference(key: MapFrames.self, value: .bounds) { [MapFrames.body: $0] }
            VStack(spacing: 6) {
                ForEach(Self.order) { region in
                    label(for: region)
                        .anchorPreference(key: MapFrames.self, value: .bounds) { [region.rawValue: $0] }
                }
            }
            .frame(width: Self.labelWidth)
        }
        .overlayPreferenceValue(MapFrames.self) { frames in
            GeometryReader { geometry in
                if let body = frames[MapFrames.body].map({ geometry[$0] }) {
                    let space = DrawingSpace(focus: SkeletonView.whole, size: body.size)

                    ForEach(Self.order) { region in
                        if let name = frames[region.rawValue].map({ geometry[$0] }) {
                            let spot = space.point(region.labelPoint)

                            NameLine(from: CGPoint(x: name.minX, y: name.midY), to: CGPoint(x: body.minX + spot.x, y: body.minY + spot.y))
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func label(for region: BodyRegion) -> some View {
        let chains = store.chains(in: region)
        let started = chains.filter { store.isStarted($0) }.count
        // Without the diseases, what there is to learn is the places themselves.
        let spots = store.maps.first { $0.region == region }?.spots ?? []
        let done = chains.isEmpty ? spots.filter { store.known.contains($0.id) }.count : started
        let total = chains.isEmpty ? spots.count : chains.count

        return Button {
            open(region)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(region.title)
                    .font(.body.weight(.heavy))
                Text(verbatim: "\(done) / \(total)")
                    .font(.body.weight(.semibold).monospacedDigit())
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: 64, alignment: .leading)
            .foregroundStyle(Theme.bone)
            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .accessibilityLabel(chains.isEmpty ? String(localized: "\(region.title), \(total)곳 중 \(done)곳 외움")
                            : String(localized: "\(region.title), 사슬 \(total)개 중 \(done)개 시작"))
        .accessibilityHint("크게 보기")
    }
}

/// Where a chain sits: its region enlarged with the bone marked. Tapping it opens it large, with the bone's name.
struct PlaceFigure: View {
    let item: StudyItem
    let region: BodyRegion
    @State private var isLarge = false

    var body: some View {
        Button {
            isLarge = true
        } label: {
            SkeletonView(focus: region.zoomRect, lit: region, pin: item.pinPoint)
                .frame(width: 84, height: 84)
                .padding(4)
                .background(Theme.mapRed, in: RoundedRectangle(cornerRadius: 14))
                .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(region.title) 그림 크게 보기")
        .fullScreenCover(isPresented: $isLarge) {
            VStack(spacing: 16) {
                HStack {
                    Text(region.title)
                        .font(.title2.weight(.black))
                    Spacer()
                    Button("닫기", systemImage: "xmark") { isLarge = false }
                        .labelStyle(.iconOnly)
                        .font(.title2.weight(.bold))
                }
                SkeletonView(focus: region.zoomRect, lit: region, pin: item.pinPoint)
                PlaceName(item: item)
            }
            .foregroundStyle(Theme.bone)
            .padding(20)
            .background(Theme.mapRed.ignoresSafeArea())
        }
    }
}

/// The bone a chain hangs on, or another of its slots, in Korean and in the original term.
struct PlaceName: View {
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let item: StudyItem
    var slot = 0
    var showsTitle = true
    var allowsOriginal = true

    var body: some View {
        let term = order.pair(item.slots[slot], item.original(at: slot))

        VStack(alignment: .leading, spacing: 2) {
            Text(term.first)
                .font(.title3.weight(.heavy))
            if allowsOriginal, let second = term.second {
                Text(second)
                    .font(.body.weight(.medium))
            }
            if showsTitle {
                Text(order.name(item.title, item.titleEn))
                    .font(.body)
                    .opacity(0.85)
            }
        }
        // The name is read in full; the picture above gives up the room.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
