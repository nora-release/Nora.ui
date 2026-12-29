// The documents LobeHub UI shows its Markdown with (MIT, see LICENSE).

enum MarkdownSamples {
    static let headings = #"""
    # Heading Level 1

    ## Heading Level 2

    ### Heading Level 3

    #### Heading Level 4

    ##### Heading Level 5
    """#

    static let stylingText = #"""
    **Bold text** and __also bold__

    *Italic text* and _also italic_

    ***Bold and italic combined***

    ~~Strikethrough text~~

    This is <sub>subscript</sub> text

    This is <sup>superscript</sup> text

    This is <ins>underlined</ins> text

    Press <kbd>mod+c</kbd>
    """#

    static let breakLines = #"""
    **Basic Usage**

    This is line 1<br>This is line 2

    This is line 1<br/>This is line 2

    **In Tables**

    |Column 1<br/>Line 2|Column 2<br>Line 2|Column 3|
    |:--|:--|:--|
    |Cell 1<br/>Text|Cell 2<br>Text|Cell 3|
    |Normal cell|Another<br/>cell|Last cell|

    **Multiple BR Tags**

    First line<br>Second line<br/>Third line

    **BR Tags with Spaces**

    Line with<br >space after
    Line with< br/>space before
    Line with< br >spaces around

    **Edge Cases**

    <br>Starting with br
    Ending with br<br/>
    <br>Multiple<br>consecutive<br/>tags
    """#

    static let quotes = #"""
    Text that is not a quote

    > Text that is a quote
    """#

    static let links = #"""
    [GitHub](https://github.com)

    [Link with title](https://github.com "GitHub Homepage")

    <https://github.com>

    <user@example.com>

    This is [a reference link][1] and this is [another reference link][github].

    [1]: https://example.com
    [github]: https://github.com "GitHub"
    """#

    static let tables = #"""
    | Name | Age | City |
    | --- | --- | --- |
    | Alice | 25 | New York |
    | Bob | 30 | London |
    | Charlie | 35 | Tokyo |

    **Aligned Tables**

    | Left-aligned | Center-aligned | Right-aligned |
    | :--- | :---: | ---: |
    | This text is left aligned | This text is center aligned | This text is right aligned |
    | `left` | `center` | `right` |
    """#

    static let images = #"""
    ![shields](https://img.shields.io/badge/Nora.ui-Swift%20package-white?labelColor=black&style=flat-square)

    ![Gallery Image](https://picsum.photos/id/1016/1200/800)

    An HTML tag may say how large a picture is, and a link around a picture opens when it is clicked.

    <a href="https://github.com/nora-release/Nora.ui"><img alt="Nora.ui on GitHub" src="https://picsum.photos/id/1018/1200/800" width="240"></a>
    """#

    static let videos = #"""
    <video src="https://interactive-examples.mdn.mozilla.net/media/cc0-videos/flower.mp4"/>
    """#

    static let inlineCode = #"""
    Use `backticks` to create inline code within text.

    **Code in Lists**

    - Use `npm start` to run the development server
    - Use `npm test` to run tests

    **Code in Tables**

    | Command | Description |
    | --- | --- |
    | `git status` | Check repository status |
    | `git add .` | Stage all changes |
    """#

    static let colors = #"""
    The background color is `#ffffff` for light mode and `#000000` for dark mode.
    """#

    static let codeBlocks = #"""
    ```typescript
    interface User {
      id: number;
      name: string;
      email: string;
    }

    function createUser(userData: Partial<User>): User {
      return {
        id: Math.random(),
        name: '',
        email: '',
        ...userData
      };
    }
    ```

    **Code blocks in lists**

    You can include code blocks within lists:

    1. First, install the dependencies:
       ```bash
       npm install
       ```

    2. Then, start the development server:
       ```bash
       npm run dev
       ```
    """#

    static let math = #"""
    This is an inline formula: $E=mc^2$

    This is an independent Fourier formula:
    $$
    f(x) = a_0 + \sum_{n=1}^{\infty} \left( a_n \cos(nx) + b_n \sin(nx) \right)
    $$

    Terms with integral signs:
    $$
    a_0 = \frac{1}{2\pi} \int_{-\pi}^{\pi} f(x) \, dx
    $$

    $$
    a_n = \frac{1}{\pi} \int_{-\pi}^{\pi} f(x) \, dx \quad \text{for} \quad n \geq 1
    $$

    $$
    b_n = \frac{1}{\pi} \int_{-\pi}^{\pi} f(x) \sin(nx) \, dx \quad \text{for} \quad n \geq 1
    $$

    This is a Taylor formula with a fraction and an extremely long test length:

    $$
    \begin{equation}
    f(x) = f(a) + f'(a)(x - a) + \frac{f''(a)}{2!}(x - a)^2 + \frac{f'''(a)}{3!}(x - a)^3 + \cdots + \frac{f^{(n)}(a)}{n!}(x - a)^n + R_n(x)
    \end{equation}
    $$

    This is an inline version of the above formula. Let's see if I'll wrap: $ f(x) = f(a) + f'(a)(x - a) + \frac{f''(a)}{2!}(x - a)^2 + \frac{f'''(a)}{3!}(x - a)^3 + \cdots + \frac{f^{(n)}(a)}{n!}(x - a)^n + R_n(x) $

    This is a formula with superscripts and subscripts:
    $$
    q_1 q_2 = (w_1 w_2 - \vec{v}_1^T \vec{v}_2, \, w_1 \vec{v}_2 + w_2 \vec{v}_1 + \vec{v}_1 \times \vec{v}_2)
    $$

    This is a formula with a tag:
    $$
    q = a + bi + cj + dk \tag{1}
    $$

    | $1$       | $2$       |
    | --------- | --------- |
    | $|3| = 3$ | $|4| = 4$ |
    """#

    static let mermaid = #"""
    ```mermaid
    sequenceDiagram
        Alice->>John: Hello John, how are you?
        John-->>Alice: Great!
        Alice-)John: See you later!
    ```
    """#

    static let htmlPreview = #"""
    ```html
    <!DOCTYPE html>
    <html>
    <head>
      <style>
        body { margin: 0; padding: 24px; font-family: sans-serif; background: #0f172a; color: #f8fafc; }
        .pill { display: inline-block; padding: 4px 10px; border-radius: 999px; background: #22d3ee; color: #0f172a; }
      </style>
    </head>
    <body>
      <h3>Hello from inside Markdown</h3>
      <p>This block is rendered by <span class="pill">HtmlPreview</span>.</p>
      <script>
        document.body.appendChild(Object.assign(document.createElement('p'), {
          textContent: 'Scripts run inside an isolated sandbox iframe.',
        }));
      </script>
    </body>
    </html>
    ```
    """#

    static let footnotes = #"""
    Here is a simple footnote[^1].

    A footnote can also have multiple lines[^2].

    [^1]: My reference.
    [^2]: To add line breaks within a footnote, prefix new lines with 2 spaces.
    """#

    static let customFootnotes = #"""
    1. Fast conversion: Convert web applications to desktop applications in minutes[^1]
    2. Usage:
    - Provides the ToDesktop Builder desktop application
    - Guides users through the conversion process through step-by-step instructions[^2]

    [^1]: [ToDesktop Official Website](https://www.todesktop.com/)
    [^2]: [ToDesktop Basics Introduction](https://www.todesktop.com/docs/introduction/basics)
    """#

    static let alerts = #"""
    > [!NOTE]
    > Useful information that users should know, even when skimming content.

    > [!TIP]
    > Helpful advice for doing things better or more easily.

    > [!IMPORTANT]
    > Key information users need to know to achieve their goal.

    > [!WARNING]
    > Urgent info that needs immediate user attention to avoid problems.

    > [!CAUTION]
    > Advises about risks or negative outcomes of certain actions.
    """#

    static let lists = #"""
    **Unordered Lists**

    - First item
    - Second item
      - Nested item
      - Another nested item
        - Double nested item

    **Ordered Lists**

    1. First item
    2. Second item
       1. Nested ordered item
       2. Another nested ordered
          1. Triple nested item

    **Mixed Lists**

    1. First ordered item
    2. Second ordered item
       - Unordered nested item
       - Another unordered nested
         1. Back to ordered nesting

    **Lists with Formatting**

    - **Bold item**
    - *Italic item*
    - Item with `inline code`
    - Item with [a link](https://example.com)
    """#

    static let taskLists = #"""
    **Basic Task Lists**

    - [x] Completed task
    - [ ] Incomplete task
    - [x] Another completed task

    **Nested Task Lists**

    - [ ] Frontend Development
      - [x] Setup project structure
      - [ ] Footer component
    - [ ] Backend Development
      - [x] Define endpoints
      - [ ] Implement authentication
    """#

    static let paragraphs = #"""
    This is the first paragraph demonstrating the text-box-trim and text-edge properties. In modern web design, typography plays a crucial role in creating readable and visually appealing content. When browsers support the text-box-trim property, we can achieve more precise control over vertical spacing, eliminating unnecessary whitespace that can affect the overall layout.

    This is the second paragraph showing how margin-inline-start and margin-inline-end create horizontal spacing for paragraphs. By setting appropriate inline margins, we can create visual separation between paragraphs while maintaining a clean, structured appearance. This approach is particularly effective for long-form content like articles, documentation, and blog posts.

    This is the third paragraph illustrating the line-height property set to 2. A generous line height significantly improves readability by providing more breathing room between lines of text. This spacing reduces visual fatigue and makes it easier for readers to follow along, especially when reading extended passages of text.

    This is the fourth paragraph explaining the text-box-trim: trim-both property. When supported by the browser, this CSS feature automatically trims the leading and trailing whitespace of text boxes, allowing for more precise control over paragraph spacing. Combined with text-edge: cap alphabetic, we can achieve professional typographic alignment.

    This is the fifth paragraph discussing practical applications of these typography techniques. These styling approaches are particularly well-suited for displaying long articles, blog content, technical documentation, and any scenario where excellent readability is essential. Proper spacing and line height can transform dense text into an enjoyable reading experience.

    This is the sixth paragraph covering the separation of concerns in typography. Paragraph spacing is controlled through margin-block-start and margin-block-end, while horizontal spacing uses margin-inline-start and margin-inline-end. This separation provides flexibility in controlling layout effects independently, allowing designers to fine-tune the visual presentation.

    This is the seventh paragraph exploring modern CSS capabilities. New CSS features like text-box-trim and text-edge give us unprecedented control over text rendering. These properties enable more precise typographic control, helping us achieve professional-grade layouts that were previously difficult to implement with traditional CSS approaches.

    This is the eighth paragraph demonstrating the visual effect of multiple paragraphs. Each paragraph benefits from appropriate horizontal margins and a line-height of 2, creating a comfortable reading rhythm. This design approach proves highly effective in long-form reading scenarios, where user comfort and comprehension are paramount.

    This is the ninth paragraph emphasizing the importance of typography in user experience. Text formatting is not merely a technical concern but a fundamental component of user experience design. Well-crafted typography helps users understand content more easily, reduces reading burden, and enhances overall usability. This is why attention to these details matters.

    This is the tenth and final paragraph concluding our exploration of paragraph styling. Through thoughtful spacing and line-height settings, we can create text layouts that are both aesthetically pleasing and highly functional. This design approach deserves consideration and application in real-world projects where readability and user experience are priorities.
    """#

    static let full = #"""
    Complete Markdown Integration Example
    --

    This demonstrates a comprehensive real-world example of how different markdown features work together in a cohesive document.

    ## AI Assistant Capabilities

    Hello! I'm an AI assistant powered by advanced language models. I can help you with various tasks:

    1. **Question Answering** - Provide detailed responses to complex queries
    2. **Information Research** - Gather and synthesize information from multiple sources
    3. **Code Development** - Write, review, and debug code in multiple languages
    4. **Concept Explanation** - Break down complex topics into understandable parts

    ## Long Paragraph Example

    This is the first paragraph demonstrating the text-box-trim and text-edge properties. In modern web design, typography plays a crucial role in creating readable and visually appealing content. When browsers support the text-box-trim property, we can achieve more precise control over vertical spacing, eliminating unnecessary whitespace that can affect the overall layout.

    This is the second paragraph showing how margin-inline-start and margin-inline-end create horizontal spacing for paragraphs. By setting appropriate inline margins, we can create visual separation between paragraphs while maintaining a clean, structured appearance. This approach is particularly effective for long-form content like articles, documentation, and blog posts.

    This is the third paragraph illustrating the line-height property set to 2. A generous line height significantly improves readability by providing more breathing room between lines of text. This spacing reduces visual fatigue and makes it easier for readers to follow along, especially when reading extended passages of text.

    This is the fourth paragraph explaining the text-box-trim: trim-both property. When supported by the browser, this CSS feature automatically trims the leading and trailing whitespace of text boxes, allowing for more precise control over paragraph spacing. Combined with text-edge: cap alphabetic, we can achieve professional typographic alignment.

    This is the fifth paragraph discussing practical applications of these typography techniques. These styling approaches are particularly well-suited for displaying long articles, blog content, technical documentation, and any scenario where excellent readability is essential. Proper spacing and line height can transform dense text into an enjoyable reading experience.

    This is the sixth paragraph covering the separation of concerns in typography. Paragraph spacing is controlled through margin-block-start and margin-block-end, while horizontal spacing uses margin-inline-start and margin-inline-end. This separation provides flexibility in controlling layout effects independently, allowing designers to fine-tune the visual presentation.

    This is the seventh paragraph exploring modern CSS capabilities. New CSS features like text-box-trim and text-edge give us unprecedented control over text rendering. These properties enable more precise typographic control, helping us achieve professional-grade layouts that were previously difficult to implement with traditional CSS approaches.

    This is the eighth paragraph demonstrating the visual effect of multiple paragraphs. Each paragraph benefits from appropriate horizontal margins and a line-height of 2, creating a comfortable reading rhythm. This design approach proves highly effective in long-form reading scenarios, where user comfort and comprehension are paramount.

    This is the ninth paragraph emphasizing the importance of typography in user experience. Text formatting is not merely a technical concern but a fundamental component of user experience design. Well-crafted typography helps users understand content more easily, reduces reading burden, and enhances overall usability. This is why attention to these details matters.

    This is the tenth and final paragraph concluding our exploration of paragraph styling. Through thoughtful spacing and line-height settings, we can create text layouts that are both aesthetically pleasing and highly functional. This design approach deserves consideration and application in real-world projects where readability and user experience are priorities.

    Thank you for exploring these markdown capabilities!

    ## React Component Implementation

    Here's a complete React component that demonstrates markdown integration:

    ```tsx
    import { memo, useMemo } from 'react';
    import ReactMarkdown from 'react-markdown';

    import { PreviewGroup } from '@/Image';
    import { useMarkdown } from '@/hooks/useMarkdown';

    import { SyntaxMarkdownProps } from '../type';
    ```

    ## Mathematical Formula Support

    Advanced mathematical expressions are fully supported through LaTeX integration:

    ### Fourier Transform
    The Fourier transform converts signals between time and frequency domains:

    $$
    f(x) = \int_{-\infty}^{\infty} \hat{f}(\xi) e^{2\pi i \xi x} d\xi
    $$

    ### Complex Analysis
    For complex functions, we can express relationships like:

    $$
    \frac{d}{dz}f(z) = \lim_{h \to 0} \frac{f(z+h) - f(z)}{h}
    $$

    ## Data Flow Visualization

    ```mermaid
    graph TD
      A[User Input] --> B[Markdown Parser]
      B --> C[Plugin Processing]
      C --> D[Component Rendering]
      D --> E[Final Output]

      B --> F[LaTeX Processing]
      F --> D

      B --> G[Mermaid Processing]
      G --> D

      B --> H[Code Highlighting]
      H --> D
    ```

    ## Feature Integration Summary

    | Feature | Status | Implementation |
    |---------|--------|----------------|
    | Headers | ✅ | Native markdown |
    | Text Formatting | ✅ | Bold, italic, strikethrough |
    | Code Blocks | ✅ | Syntax highlighting + annotations |
    | Math Formulas | ✅ | LaTeX via KaTeX |
    | Diagrams | ✅ | Mermaid integration |
    | Tables | ✅ | GitHub-flavored markdown |
    | Task Lists | ✅ | Interactive checkboxes |
    | Footnotes | ✅ | Reference system |
    """#
}
