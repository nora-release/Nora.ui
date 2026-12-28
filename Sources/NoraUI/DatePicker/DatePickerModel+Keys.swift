import AppKit

extension DatePickerModel {
    /// Takes a key pressed while the card is up: Return, Tab, and the arrows on the panels of tiles
    /// and on the clock. The arrows are the text's on a panel of dates.
    func handleKey(_ event: NSEvent) -> Bool {
        handleKey(event.keyCode, modifiers: event.modifierFlags)
    }

    func handleKey(_ code: UInt16, modifiers: NSEvent.ModifierFlags = []) -> Bool {
        guard modifiers.isDisjoint(with: [.command, .control, .option]) else { return false }
        switch code {
        case 36, 76:
            if let keyCell { pick(cell: keyCell) } else { enterKey() }
            return true
        case 48:
            // The focus moves on by itself.
            trigger(active, .leave)
            return false
        default:
            if clockHasKeys, let direction = Self.clockKeys[code] {
                step(clockUnit, by: direction)
                return true
            }
            return moveTile(code)
        }
    }

    private static let clockKeys: [UInt16: Int] = [123: -1, 124: 1, 125: -1, 126: 1]

    /// How far a key goes on a panel of tiles: along a row, to the next row, or a page.
    private func moved(_ date: Date, _ code: UInt16) -> Date? {
        let unit: Calendar.Component, column: Int, row: Int, page: Int
        switch mode {
        case .month: (unit, column, row, page) = (.month, 1, 3, 12)
        case .quarter: (unit, column, row, page) = (.month, 3, 12, 12)
        case .year: (unit, column, row, page) = (.year, 1, 3, 10)
        case .decade: (unit, column, row, page) = (.year, 10, 30, 100)
        case .time, .date, .week: return nil
        }
        let math = setup.math
        switch code {
        case 123: return math.add(-column, unit, to: date)
        case 124: return math.add(column, unit, to: date)
        case 126: return math.add(-row, unit, to: date)
        case 125: return math.add(row, unit, to: date)
        case 116: return math.add(-page, unit, to: date)
        case 121: return math.add(page, unit, to: date)
        case 115: return math.page(date, mode)
        case 119: return math.cells(date, mode).last { $0.inView }?.date
        default: return nil
        }
    }

    /// Moves the tile the arrows are on, from the one picked when it shows, and turns the page after it.
    private func moveTile(_ code: UInt16) -> Bool {
        let math = setup.math
        let shown = (0 ..< pageCount).map { math.page(page($0), mode) }
        let isShown = { (date: Date) in shown.contains(math.page(date, self.mode)) }
        let picked = setup.isMultiple ? draft.last ?? nil : draft[active]
        let from = [keyCell, picked].compactMap { $0 }.first(where: isShown)
        guard let goal = moved(from ?? pages[active], code) else { return false }
        // The first key only shows where the arrows start.
        let next = from == nil ? pages[active] : goal
        if !isShown(next) {
            show(next < shown[0] ? next : math.turn(next, by: 1 - pageCount, mode), .panel)
        }
        keyCell = math.start(next, mode)
        return true
    }
}
