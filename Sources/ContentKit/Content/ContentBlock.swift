/// A part of a text, in the order it is read: its Markdown, and what is drawn between it.
public enum ContentBlock: Equatable, Sendable {
    case markdown(String)
    /// What the model thought, which a reply may hold in tags of its own.
    case reasoning(title: String, text: String)
    case attachment(MediaAttachment)
    case rich(RichContent)
}
