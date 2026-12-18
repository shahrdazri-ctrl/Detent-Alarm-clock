import SwiftUI

@MainActor struct AlarmSlotRailView: View {
    let model: ConsoleViewModel
    var body: some View {
        let p = model.palette
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(model.slots, id: \.id) { slot in
                        let selected = model.active === slot
                        Button {
                            model.active = slot
                            model.click()
                        } label: {
                            HStack(spacing: 8) {
                                Text(String(format: "%02d · %02d:%02d", slot.slotNumber, slot.hour, slot.minute))
                                HardwareLEDIndicator(isLit: slot.isEnabled, color: p.hardwareAccent)
                            }.padding(.horizontal, 14).frame(height: 44)
                                .foregroundStyle(selected ? p.lcdPrimaryDigit : p.primaryInk)
                                .background(selected ? p.lcdCavity : p.chassisBase, in: Capsule())
                        }
                        .id(slot.id)
                        .accessibilityIdentifier("alarm_slot_\(slot.slotNumber)")
                        .contextMenu {
                            if slot.slotNumber > 1 {
                                Button("Delete slot", role: .destructive) { model.removeSlot(slot) }
                            }
                        }
                    }
                    Button(action: model.addSlot) {
                        Text(model.isPro ? "+ SLOT" : "+ SLOT · PRO").padding(.horizontal, 16).frame(height: 44)
                            .overlay(Capsule().strokeBorder(p.secondaryInk, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                    }.accessibilityIdentifier("console_add_slot")
                }.buttonStyle(.plain).font(.system(size: 12, weight: .bold, design: .monospaced))
            }
            .onChange(of: model.active.id) { _, id in reader.scrollTo(id, anchor: .center) }
        }
    }
}
