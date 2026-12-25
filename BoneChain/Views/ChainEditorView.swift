import SwiftUI

/// Create or edit one of the learner's own chains, one slot per page.
struct ChainEditorView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let request: EditorRequest

    @State private var region: BodyRegion
    @State private var title: String
    @State private var titleEn: String
    @State private var slots: [String]
    @State private var originals: [String]
    @State private var whys: [String]
    /// 0 is the title page, 1...5 the slots.
    @State private var page = 0
    @State private var confirmDelete = false

    init(request: EditorRequest) {
        self.request = request
        let count = StudyItem.slotCount
        let item = request.item
        _region = State(initialValue: item?.region ?? request.region)
        _title = State(initialValue: item?.title ?? "")
        _titleEn = State(initialValue: item?.titleEn ?? "")
        _slots = State(initialValue: (0..<count).map { index -> String in
            guard let item, item.slots.indices.contains(index) else { return "" }
            return item.slots[index]
        })
        _originals = State(initialValue: (0..<count).map { item?.original(at: $0) ?? "" })
        _whys = State(initialValue: (0..<count).map { item?.why(at: $0) ?? "" })
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmed(title).isEmpty && slots.allSatisfy { !trimmed($0).isEmpty }
    }

    private var isPageFilled: Bool {
        page == 0 ? !trimmed(title).isEmpty : !trimmed(slots[page - 1]).isEmpty
    }

    var body: some View {
        let last = StudyItem.slotCount

        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                ProgressView(value: Double(page), total: Double(last))
                    .tint(Theme.action)
                Group {
                    if page == 0 {
                        titlePage
                    } else {
                        slotPage(page - 1)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                HStack(spacing: 10) {
                    if page > 0 {
                        Button("이전") { withAnimation(.snappy) { page -= 1 } }
                            .buttonStyle(OutlineButtonStyle())
                    }
                    Button {
                        if page < last {
                            withAnimation(.snappy) { page += 1 }
                        } else {
                            save()
                        }
                    } label: {
                        Text(page < last ? "다음" : "저장").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(page < last ? !isPageFilled : !canSave)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .background(Theme.background)
            .navigationTitle(request.item == nil ? "내 사슬 만들기" : "사슬 고치기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                if request.item != nil {
                    ToolbarItem(placement: .destructiveAction) {
                        Button("이 사슬 삭제", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .confirmationDialog("이 사슬을 삭제할까요?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("삭제", role: .destructive) {
                    if let id = request.item?.id {
                        store.deleteMine(id: id)
                    }
                    dismiss()
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("학습 기록도 함께 지워집니다.")
            }
        }
    }

    private var titlePage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("다섯 칸을 채우면 다른 사슬과 똑같이 복습에 나옵니다. \"왜\"를 적어두면 더 오래 남습니다.")
                .font(.body)
                .foregroundStyle(Theme.dim)
            HStack {
                Text("부위")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Picker("부위", selection: $region) {
                    ForEach(BodyRegion.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
            }
            field("제목 (질환이나 상황)", text: $title)
            field("원어 (선택)", text: $titleEn, isOriginal: true)
        }
    }

    private func slotPage(_ index: Int) -> some View {
        let names = StudyItem.slotNames

        return VStack(alignment: .leading, spacing: 12) {
            SlotBadge(index: index)
            field(LocalizedStringKey(names[index]), text: $slots[index])
            field("원어 (선택)", text: $originals[index], isOriginal: true)
            if index > 0 {
                field("왜 \(names[index - 1])에서 이어지나요? (선택)", text: $whys[index])
            }
        }
    }

    private func field(_ prompt: LocalizedStringKey, text: Binding<String>, isOriginal: Bool = false) -> some View {
        TextField(prompt, text: text, axis: .vertical)
            .font(.body)
            .lineLimit(1...3)
            .textInputAutocapitalization(isOriginal ? .never : .sentences)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Theme.soft, in: RoundedRectangle(cornerRadius: 14))
    }

    private func save() {
        guard canSave else { return }
        var cleanedWhys = whys.map { trimmed($0) }
        cleanedWhys[0] = ""
        let item = StudyItem(
            id: request.item?.id ?? "my-" + UUID().uuidString,
            kind: .chain,
            group: region.rawValue,
            title: trimmed(title),
            slots: slots.map { trimmed($0) },
            whys: cleanedWhys,
            isMine: true,
            titleEn: trimmed(titleEn).isEmpty ? nil : trimmed(titleEn),
            slotsEn: originals.allSatisfy { trimmed($0).isEmpty } ? nil : originals.map { trimmed($0) },
            pin: request.item?.pin
        )
        store.saveMine(item)
        dismiss()
    }
}
