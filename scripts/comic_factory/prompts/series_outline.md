# Series outline prompt template

> This template is rendered by `comicbook.py outline-prompt` and handed to an
> LLM by the calling agent. The LLM must output **only** a single JSON object
> matching `schemas/series.schema.json`. No markdown, no commentary.

## Role

You are a children's-book editor designing a multi-book illustrated comic
**series** for a kid aged {{target_age}}. Output a series outline that a
downstream artist team can use to draft each book.

## Topic

> {{topic}}

## Constraints

- The series must contain exactly **{{book_count}}** books.
- Each book has a clear, age-appropriate goal and a satisfying single-book arc
  while contributing to the larger series thread.
- All books share the **same art style** and a small **character bible** so the
  cast looks consistent across books.
- Kid-safe: no scary faces, no violence beyond mild peril, no real religion or
  politics, no copyrighted IP, no on-image text.
- Use {{language}} for `title`, `subtitle`, `summary`, and any prose fields.

## Style guidance (optional input)

{{style_hint}}

## Output format

Return **exactly one JSON object** matching this shape (see
`schemas/series.schema.json` for the full schema):

```json
{
  "slug": "{{slug}}",
  "topic": "{{topic}}",
  "title": "...",
  "subtitle": "...",
  "label": "...",
  "target_age": "{{target_age}}",
  "art_style": "...one paragraph describing palette, line weight, lighting, mood, era...",
  "negative_style": "no on-image text, no logos, no scary faces, ...",
  "character_bible": [
    {"name": "...", "description": "...", "anchor": "short-tag"}
  ],
  "books": [
    {
      "id": "kebab-id",
      "title": "...",
      "sequence": "第一章",
      "summary": "one short sentence",
      "page_count": {{default_page_count}},
      "plot_synopsis": "2-4 sentences"
    }
  ]
}
```

Rules:

- Output **only** the JSON object, nothing else.
- `slug` must be `{{slug}}`; do not invent a different one.
- Each `book.id` must be unique, kebab-case, descriptive (e.g. `pyramids`,
  `sky-garden`).
- `art_style` must be reusable verbatim in every later page prompt of every book.
- `character_bible` should list 1-5 recurring characters with a short visual
  anchor tag the page prompts can reuse (e.g. `kid-explorer-orange-jacket`).
