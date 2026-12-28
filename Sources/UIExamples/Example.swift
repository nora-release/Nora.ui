import Hugeicons
import SwiftUI

/// The groups the examples window's sidebar sorts controls into, in the order LobeHub UI's
/// documentation lists them.
enum ExampleCategory: String, CaseIterable, Identifiable {
    case general = "General"
    case dataDisplay = "Data Display"
    case dataEntry = "Data Entry"
    case effect = "Effect"
    case feedback = "Feedback"
    case layout = "Layout"
    case navigation = "Navigation"
    case spline = "Spline"
    case theme = "Theme"
    case typography = "Typography"
    case utils = "Utils"

    var id: Self { self }

    /// The controls in this group, by name with case ignored, as the sidebar lists them.
    var examples: [Example] {
        Example.allCases.filter { $0.category == self }.sorted { $0.title.caseInsensitiveCompare($1.title) == .orderedAscending }
    }
}

/// Each control the examples window shows.
enum Example: String, CaseIterable, Identifiable {
    case accordion
    case agenda
    case animatedNumber
    case carousel
    case collapsible
    case descriptions
    case emojiPicker
    case empty
    case actionIcon
    case actionIconGroup
    case block
    case icon
    case tabs
    case select
    case autoComplete
    case button
    case tooltip
    case hotkey
    case dropdownMenu
    case contextMenu
    case flex
    case text
    case divider
    case citation
    case followUp
    case glideHighlight
    case breadcrumb
    case steps
    case pagination
    case list
    case grid
    case toc
    case tag
    case progressiveBlur
    case scrollArea
    case scrollShadow
    case draggablePanel
    case input
    case fileTypeIcon
    case image
    case copyButton
    case highlighter
    case alert
    case drawer
    case floatingPanel
    case badge
    case progress
    case toast
    case avatar
    case switchControl
    case checkbox
    case radio
    case buttonGroup
    case chipSelect
    case imageSelect
    case slider
    case rate
    case hotkeyInput
    case searchBar
    case combobox
    case colorPicker
    case colorSwatches
    case datePicker
    case spotlight
    case form
    case segmented
    case toggleGroup
    case upload
    case popover
    case codeDiff
    case markdown
    case mathFormula
    case mermaid
    case qrCode
    case skeleton
    case snippet
    case sortableList
    case table
    case tree
    case modal
    case spin

    var id: Self { self }

    var title: String {
        switch self {
        case .actionIcon: "ActionIcon"
        case .actionIconGroup: "ActionIconGroup"
        case .block: "Block"
        case .icon: "Icon"
        case .tabs: "Tabs"
        case .select: "Select"
        case .autoComplete: "AutoComplete"
        case .button: "Button"
        case .tooltip: "Tooltip"
        case .hotkey: "Hotkey"
        case .dropdownMenu: "DropdownMenu"
        case .contextMenu: "ContextMenu"
        case .flex: "Flex"
        case .text: "Text"
        case .divider: "Divider"
        case .citation: "Citation"
        case .followUp: "FollowUp"
        case .glideHighlight: "GlideHighlight"
        case .breadcrumb: "Breadcrumb"
        case .steps: "Steps"
        case .pagination: "Pagination"
        case .list: "List"
        case .grid: "Grid"
        case .tag: "Tag"
        case .progressiveBlur: "ProgressiveBlur"
        case .scrollArea: "ScrollArea"
        case .scrollShadow: "ScrollShadow"
        case .draggablePanel: "DraggablePanel"
        case .toc: "Toc"
        case .input: "Input"
        case .fileTypeIcon: "FileTypeIcon"
        case .image: "Image"
        case .copyButton: "CopyButton"
        case .highlighter: "Highlighter"
        case .alert: "Alert"
        case .drawer: "Drawer"
        case .floatingPanel: "FloatingPanel"
        case .badge: "Badge"
        case .progress: "Progress"
        case .toast: "Toast"
        case .avatar: "Avatar"
        case .accordion: "Accordion"
        case .agenda: "Agenda"
        case .animatedNumber: "AnimatedNumber"
        case .carousel: "Carousel"
        case .collapsible: "Collapsible"
        case .descriptions: "Descriptions"
        case .emojiPicker: "EmojiPicker"
        case .empty: "Empty"
        case .switchControl: "Switch"
        case .checkbox: "Checkbox"
        case .radio: "Radio"
        case .buttonGroup: "ButtonGroup"
        case .chipSelect: "ChipSelect"
        case .imageSelect: "ImageSelect"
        case .slider: "Slider"
        case .rate: "Rate"
        case .hotkeyInput: "HotkeyInput"
        case .searchBar: "SearchBar"
        case .combobox: "Combobox"
        case .colorPicker: "ColorPicker"
        case .colorSwatches: "ColorSwatches"
        case .datePicker: "DatePicker"
        case .spotlight: "Spotlight"
        case .form: "Form"
        case .segmented: "Segmented"
        case .toggleGroup: "ToggleGroup"
        case .upload: "Upload"
        case .popover: "Popover"
        case .qrCode: "QRCode"
        case .skeleton: "Skeleton"
        case .codeDiff: "CodeDiff"
        case .markdown: "Markdown"
        case .mathFormula: "MathFormula"
        case .mermaid: "Mermaid"
        case .snippet: "Snippet"
        case .sortableList: "SortableList"
        case .table: "Table"
        case .tree: "Tree"
        case .modal: "Modal"
        case .spin: "Spin"
        }
    }

    var category: ExampleCategory {
        switch self {
        case .actionIcon, .actionIconGroup, .block, .icon, .citation, .followUp, .glideHighlight: .general
        case .tabs: .navigation
        case .select, .autoComplete, .input, .copyButton, .switchControl, .checkbox, .radio, .buttonGroup, .chipSelect, .imageSelect, .slider, .rate, .hotkeyInput, .form, .searchBar, .combobox, .colorPicker, .colorSwatches, .datePicker, .emojiPicker, .segmented, .toggleGroup, .upload: .dataEntry
        case .button: .general
        case .spotlight: .effect
        case .accordion, .agenda, .animatedNumber, .carousel, .collapsible, .descriptions, .empty, .tooltip, .hotkey, .tag, .fileTypeIcon, .highlighter, .image, .avatar, .codeDiff, .markdown, .mathFormula, .mermaid, .popover, .qrCode, .skeleton, .snippet, .sortableList, .table, .tree: .dataDisplay
        case .dropdownMenu, .contextMenu, .breadcrumb, .steps, .pagination, .list, .toc: .navigation
        case .flex, .divider, .draggablePanel, .grid, .progressiveBlur, .scrollArea, .scrollShadow: .layout
        case .text: .typography
        case .alert, .badge, .drawer, .floatingPanel, .modal, .progress, .spin, .toast: .feedback
        }
    }

    var icone: Hugeicon {
        switch self {
        case .actionIcon: .settings02
        case .actionIconGroup: .ellipsis
        case .block: .appStore
        case .icon: .imageAdd01
        case .tabs: .layout01
        case .select: .unfoldMore
        case .autoComplete: .search01
        case .button: .cursor01
        case .tooltip: .informationCircle
        case .hotkey: .command
        case .dropdownMenu: .menu01
        case .contextMenu: .cursorInWindow
        case .flex: .layout2Column
        case .text: .textFont
        case .divider: .solidLine01
        case .citation: .quoteDown
        case .followUp: .bubbleChatQuestion
        case .glideHighlight: .cursorMagicSelection01
        case .breadcrumb: .arrowRightDouble
        case .steps: .workflowSquare01
        case .pagination: .moreHorizontalSquare01
        case .list: .listView
        case .grid: .gridView
        case .tag: .tag01
        case .avatar: .userCircle
        case .accordion: .listCollapse
        case .agenda: .calendar01
        case .animatedNumber: .arrowUp10
        case .carousel: .carouselHorizontal
        case .collapsible: .unfoldMore
        case .descriptions: .leftToRightListBullet
        case .emojiPicker: .smile
        case .empty: .inbox
        case .switchControl: .toggleOn
        case .checkbox: .checkmarkSquare02
        case .radio: .radioButton
        case .buttonGroup: .layout3Column
        case .chipSelect: .checkList
        case .imageSelect: .imageDone01
        case .slider: .slidersHorizontal
        case .rate: .star
        case .hotkeyInput: .keyboard
        case .searchBar: .search01
        case .combobox: .searchList01
        case .colorPicker: .colorPicker
        case .colorSwatches: .paintBoard
        case .datePicker: .calendar03
        case .spotlight: .flashlight
        case .form: .checkList
        case .segmented: .segment
        case .toggleGroup: .toggleOn
        case .upload: .upload01
        case .popover: .messageQuestion
        case .qrCode: .qrCode
        case .skeleton: .layout03
        case .codeDiff: .gitCompare
        case .markdown: .fileText
        case .mathFormula: .functionOfX
        case .mermaid: .flowchart01
        case .snippet: .commandLine
        case .sortableList: .dragDropVertical
        case .table: .table
        case .tree: .folderTree
        case .modal: .browser
        case .spin: .loading03
        case .progressiveBlur: .blur
        case .scrollArea: .scrollVertical
        case .draggablePanel: .panelLeft
        case .scrollShadow: .layerMask01
        case .toc: .leftToRightListBullet
        case .input: .inputText
        case .fileTypeIcon: .file01
        case .image: .image01
        case .copyButton: .copy01
        case .highlighter: .sourceCode
        case .alert: .alertCircle
        case .drawer: .panelRight
        case .floatingPanel: .bubbleChatAdd
        case .badge: .notificationBubble
        case .progress: .loading03
        case .toast: .notification01
        }
    }

    @MainActor @ViewBuilder var page: some View {
        switch self {
        case .actionIcon: ActionIconExample()
        case .actionIconGroup: ActionIconGroupExample()
        case .block: BlockExample()
        case .icon: IconExample()
        case .tabs: TabsExample()
        case .select: SelectExample()
        case .autoComplete: AutoCompleteExample()
        case .button: ButtonExample()
        case .tooltip: TooltipExample()
        case .hotkey: HotkeyExample()
        case .dropdownMenu: DropdownMenuExample()
        case .contextMenu: ContextMenuExample()
        case .flex: FlexExample()
        case .text: TextExample()
        case .divider: DividerExample()
        case .citation: CitationExample()
        case .followUp: FollowUpExample()
        case .glideHighlight: GlideHighlightExample()
        case .breadcrumb: BreadcrumbExample()
        case .steps: StepsExample()
        case .pagination: PaginationExample()
        case .list: ListExample()
        case .grid: GridExample()
        case .tag: TagExample()
        case .avatar: AvatarExample()
        case .accordion: AccordionExample()
        case .agenda: AgendaExample()
        case .animatedNumber: AnimatedNumberExample()
        case .carousel: CarouselExample()
        case .collapsible: CollapsibleExample()
        case .descriptions: DescriptionsExample()
        case .emojiPicker: EmojiPickerExample()
        case .empty: EmptyExample()
        case .switchControl: SwitchExample()
        case .checkbox: CheckboxExample()
        case .radio: RadioExample()
        case .buttonGroup: ButtonGroupExample()
        case .chipSelect: ChipSelectExample()
        case .imageSelect: ImageSelectExample()
        case .slider: SliderExample()
        case .rate: RateExample()
        case .hotkeyInput: HotkeyInputExample()
        case .searchBar: SearchBarExample()
        case .combobox: ComboboxExample()
        case .colorPicker: ColorPickerExample()
        case .colorSwatches: ColorSwatchesExample()
        case .datePicker: DatePickerExample()
        case .spotlight: SpotlightExample()
        case .form: FormExample()
        case .segmented: SegmentedExample()
        case .toggleGroup: ToggleGroupExample()
        case .upload: UploadExample()
        case .popover: PopoverExample()
        case .qrCode: QRCodeExample()
        case .skeleton: SkeletonExample()
        case .codeDiff: CodeDiffExample()
        case .markdown: MarkdownExample()
        case .mathFormula: MathFormulaExample()
        case .mermaid: MermaidExample()
        case .snippet: SnippetExample()
        case .sortableList: SortableListExample()
        case .table: TableExample()
        case .tree: TreeExample()
        case .modal: ModalExample()
        case .spin: SpinExample()
        case .progressiveBlur: ProgressiveBlurExample()
        case .scrollArea: ScrollAreaExample()
        case .draggablePanel: DraggablePanelExample()
        case .scrollShadow: ScrollShadowExample()
        case .toc: TocExample()
        case .input: InputExample()
        case .fileTypeIcon: FileTypeIconExample()
        case .image: ImageExample()
        case .copyButton: CopyButtonExample()
        case .highlighter: HighlighterExample()
        case .alert: AlertExample()
        case .drawer: DrawerExample()
        case .floatingPanel: FloatingPanelExample()
        case .badge: BadgeExample()
        case .progress: ProgressExample()
        case .toast: ToastExample()
        }
    }
}
