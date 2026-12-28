import SwiftUI
import ThemeKit
import NoraUI

/// Highlighter, laid out as LobeHub UI documents it: the default, full featured and custom actions,
/// then the parameters of Highlighter and SyntaxHighlighter.
struct HighlighterExample: View {
    var body: some View {
        ExamplePage(
            title: "Highlighter",
            summary: "The Highlighter component is used to display syntax-highlighted code blocks with powerful features like code copying, language selection, and custom themes. It supports multiple display variants, expandable views, and customizable actions."
        ) {
            HighlighterDefaultDemo()
            HighlighterFullFeaturedDemo()
            ExampleBlock(title: "Actions Render", code: HighlighterCode.actionsRender) {
                HighlighterActionsRenderDemo()
            }
            HighlighterAPIs()
        }
    }
}

/// The code LobeHub UI's demos highlight.
enum HighlighterSample {
    static let code = """
// Using 'typeof' to infer types
const person = { name: "Alice", age: 30 };
type PersonType = typeof person;  // { name: string; age: number }

// 'satisfies' to ensure a type matches but allows more specific types
type Animal = { name: string };
const dog = { name: "Buddy", breed: "Golden Retriever" } satisfies Animal;

// Generics with 'extends' and default values
function identity<T extends number | string = string>(arg: T): T {
  return arg;
}

let str = identity();  // Default type is string
let num = identity(42);  // T inferred as number

// 'extends' with interface and class
interface HasLength {
  length: number;
}

function logLength<T extends HasLength = string>(arg: T): void {
  console.log(arg.length);
}

logLength("Hello");    // OK: string has length (default is string)
logLength([1, 2, 3]);  // OK: array has length
// logLength(123);      // Error: number doesn't have length

// 'typeof' with functions
function add(x: number, y: number): number {
  return x + y;
}

type AddFunctionType = typeof add;  // (x: number, y: number) => number

// Generic interfaces with 'extends' and default types
interface Box<T extends object = { message: string }> {
  content: T;
}

let defaultBox: Box = { content: { message: "Hello" } };  // Uses default type
let customBox: Box<{ status: number }> = { content: { status: 200 } };

// Complex example with 'satisfies' and default generics
type Task = {
  title: string;
  description?: string;
  completed: boolean;
};

const myTask = {
  title: "Learn TypeScript",
  completed: false,
  priority: "High",
} satisfies Task;  // Allows priority but ensures Task structure

// Generic function with default type
function wrapInArray<T = string>(value: T): T[] {
  return [value];
}

const stringArray = wrapInArray();  // Default to string
const numberArray = wrapInArray(42);  // T inferred as number

/**
 * Combines two generic types into a tuple.
 *
 * @template T - The first type.
 * @template U - The second type.
 * @param {T} first - The first value.
 * @param {U} second - The second value.
 * @returns {[T, U]} A tuple containing both values.
 */
function combine<T, U>(first: T, second: U): [T, U] {
  return [first, second];
}
"""
}

private struct HighlighterDefaultDemo: View {
    @State private var code = HighlighterSample.code
    @State private var copyable = true
    @State private var language = "tsx"
    @State private var shadow = false
    @State private var showLanguage = true
    @State private var variant = HighlighterVariant.filled
    @State private var wrap = false

    var body: some View {
        ExampleBlock(
            title: "Default",
            note: "The code takes the current theme's code theme, as all of Nora's code does; switch the theme in the sidebar to see another.",
            code: HighlighterCode.basic(copyable: copyable, language: language, shadow: shadow, showLanguage: showLanguage, variant: variant, wrap: wrap)
        ) {
            ExampleTextControl(name: "children", value: $code)
            ExampleControl(name: "copyable", value: $copyable)
            ExampleTextControl(name: "language", value: $language)
            ExampleControl(name: "shadow", value: $shadow)
            ExampleControl(name: "showLanguage", value: $showLanguage)
            ExampleControl(name: "variant", values: HighlighterVariant.allCases, value: $variant)
            ExampleControl(name: "wrap", value: $wrap)
        } content: {
            Highlighter(code, language: language, copyable: copyable, showLanguage: showLanguage, variant: variant, shadow: shadow, wrap: wrap)
                .frame(maxHeight: 420)
        }
    }
}

private struct HighlighterFullFeaturedDemo: View {
    @State private var allowChangeLanguage = true
    @State private var code = HighlighterSample.code
    @State private var copyable = true
    @State private var fileName = ""
    @State private var language = "tsx"
    @State private var shadow = false
    @State private var showLanguage = true
    @State private var variant = HighlighterVariant.filled
    @State private var wrap = false

    var body: some View {
        ExampleBlock(
            title: "Full Featured",
            code: HighlighterCode.fullFeatured(
                allowChangeLanguage: allowChangeLanguage, copyable: copyable, fileName: fileName, language: language,
                shadow: shadow, showLanguage: showLanguage, variant: variant, wrap: wrap
            )
        ) {
            ExampleControl(name: "allowChangeLanguage", value: $allowChangeLanguage)
            ExampleTextControl(name: "children", value: $code)
            ExampleControl(name: "copyable", value: $copyable)
            ExampleTextControl(name: "fileName", value: $fileName)
            ExampleTextControl(name: "language", value: $language)
            ExampleControl(name: "shadow", value: $shadow)
            ExampleControl(name: "showLanguage", value: $showLanguage)
            ExampleControl(name: "variant", values: HighlighterVariant.allCases, value: $variant)
            ExampleControl(name: "wrap", value: $wrap)
        } content: {
            Highlighter(
                code, language: language, copyable: copyable, showLanguage: showLanguage, variant: variant,
                shadow: shadow, wrap: wrap, fullFeatured: true, allowChangeLanguage: allowChangeLanguage, fileName: fileName
            )
            .frame(maxHeight: 460, alignment: .top)
        }
    }
}

private struct HighlighterActionsRenderDemo: View {
    @State private var alert: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Highlighter(HighlighterSample.code, language: "tsx", fullFeatured: true) { context in
                context.originalNode
                ActionIcon(icon: .alertCircle, size: context.actionIconSize) {
                    alert = "\(context.language): \(context.content.count) characters"
                }
            }
            .frame(maxHeight: 360, alignment: .top)
            ExampleCode("onClick: \(alert ?? "-")")
        }
    }
}

/// Highlighter's and SyntaxHighlighter's parameters, as LobeHub UI's documentation lists them.
private struct HighlighterAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Highlighter").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Code takes the current theme's code theme, so LobeHub UI's theme is left out, and so are animated (a streaming fade) and the deprecated enableTransformer.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "code", description: "The code; leading and trailing whitespace is trimmed", type: "String", defaultValue: "-"),
                .init(property: "language", description: "Its language by id or alias", type: "String", defaultValue: "\"markdown\""),
                .init(property: "copyable", description: "Shows a copy button", type: "Bool", defaultValue: "true"),
                .init(property: "showLanguage", description: "Shows the language: a tag on hover, or the header's title when full featured", type: "Bool", defaultValue: "true"),
                .init(property: "variant", description: "filled, outlined or borderless", type: "HighlighterVariant", defaultValue: ".filled"),
                .init(property: "shadow", description: "Lifts the container with a shadow", type: "Bool", defaultValue: "false"),
                .init(property: "wrap", description: "Wraps long lines rather than scrolling sideways", type: "Bool", defaultValue: "false"),
                .init(property: "actionIconSize", description: "The size of the actions' icons; full featured, .small", type: "ActionIconSize?", defaultValue: "28 × 16"),
                .init(property: "fullFeatured", description: "Puts the code under a header with its language, actions and a fold toggle", type: "Bool", defaultValue: "false"),
                .init(property: "allowChangeLanguage", description: "Full featured: the header's title is a searchable select of the languages", type: "Bool", defaultValue: "false"),
                .init(property: "collapsible", description: "Full featured: the header folds and unfolds the code; false keeps it shown", type: "Bool", defaultValue: "true"),
                .init(property: "defaultExpand", description: "Full featured: whether the code starts unfolded", type: "Bool", defaultValue: "true"),
                .init(property: "fileName", description: "Full featured: the header's title and icon in place of the language's", type: "String?", defaultValue: "-"),
                .init(property: "icon", description: "Full featured: the header's icon in place of the language's file icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "actionsRender", description: "Builds the actions from the copy button (originalNode), the code, its language and the icon size", type: "(HighlighterActionsContext) -> some View", defaultValue: "-"),
                .init(property: "bodyRender", description: "Builds the body from the highlighted code (originalNode), the code and its language", type: "(HighlighterBodyContext) -> some View", defaultValue: "-"),
            ])
            SwiftUI.Text("SyntaxHighlighter").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "code", description: "Code content to highlight", type: "String", defaultValue: "-"),
                .init(property: "language", description: "Programming language for syntax highlighting", type: "String?", defaultValue: "-"),
                .init(property: "variant", description: "Visual style variant: a padded variant puts 16 points around the code", type: "HighlighterVariant", defaultValue: ".borderless"),
                .init(property: "wrap", description: "Wraps long lines rather than scrolling sideways", type: "Bool", defaultValue: "false"),
            ])
        }
    }
}
