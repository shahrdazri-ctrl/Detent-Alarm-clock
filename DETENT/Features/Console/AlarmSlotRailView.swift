import SwiftUI

@MainActor struct AlarmSlotRailView: View {
    let model: ConsoleViewModel
    var body: some View {
        let p = model.palette
        HStack(spacing: 6) {
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(model.slots, id: \.id) { slot in
                            let selected = model.active === slot
                            Button {
                                model.active = slot
                                model.click()
                            } label: {
                                HStack(spacing: 6) {
                                    HardwareLEDIndicator(isLit: slot.isEnabled, color: p.hardwareAccent)
                                    Text(AlarmReadout.time(hour: slot.hour, minute: slot.minute,
                                                           use24HourClock: model.prefs.use24HourClock))
                                }
                                .padding(.horizontal, 12).frame(height: 44)
                                .foregroundStyle(selected ? p.lcdPrimaryDigit : p.primaryInk)
                                .background(selected ? p.lcdCavity : p.chassisPlate, in: Capsule())
                            }
                            .id(slot.id)
                            .accessibilityLabel("Alarm \(slot.slotNumber), " + slot.label)
                            .accessibilityValue(AlarmReadout.time(hour: slot.hour, minute: slot.minute,
                                use24HourClock: model.prefs.use24HourClock) + (slot.isEnabled ? " armed" : " off"))
                            .accessibilityAddTraits(selected ? .isSelected : [])
                            .accessibilityIdentifier("alarm_slot_\(slot.slotNumber)")
                            .contextMenu {
                                if slot.slotNumber > 1 {
                                    Button("Delete slot", role: .destructive) { model.removeSlot(slot) }
                                }
                            }
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .onChange(of: model.active.id) { _, id in reader.scrollTo(id, anchor: .center) }
            }
            Button(action: model.addSlot) {
                HStack(spacing: 4) {
                    Image(systemName: "plus").font(.system(size: 15, weight: .bold))
                    if !model.isPro { Text("PRO").font(HardwareType.label) }
                }
                .padding(.horizontal, 8).frame(minWidth: 44, minHeight: 44)
                .overlay(Capsule().strokeBorder(p.secondaryInk, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            }
            .accessibilityLabel(model.isPro ? "Add alarm" : "Add alarm with Pro")
            .accessibilityIdentifier("console_add_slot")
        }
        .buttonStyle(.plain).font(.system(size: 13, weight: .bold, design: .monospaced))
    }
}
