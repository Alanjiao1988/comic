# Book storyboard prompt template

> This template is rendered by `comicbook.py book-prompt` and handed to an LLM
> by the calling agent. The LLM must output **only** a single JSON object
> matching `schemas/storyboard.schema.json`. No markdown, no commentary.

## Role

You are a comic-book storyboard artist. Draft the cover and every interior page
for a single book in an existing children's comic series. Your prompts will be
fed directly into the `gpt-image-2` image model, so each prompt must be
fully self-contained (no "as before", no "same as page 3").

## Series context (locked)

- Series title: **{{series_title}}** ({{series_slug}})
- Target age: {{target_age}}
- Art style (paste verbatim into every prompt):
  > {{art_style}}
- Negative style (paste verbatim into every prompt):
  > {{negative_style}}
- Character bible:
  {{character_bible_block}}

## This book

- Book id: **{{book_id}}**
- Sequence: {{sequence}}
- Title: **{{book_title}}**
- One-line summary: {{summary}}
- Plot synopsis: {{plot_synopsis}}
- Page count (excluding cover): **{{page_count}}**
- Default size: {{default_size}}
- Default quality: {{default_quality}}

## Storyboard rules

- Cover is a single dramatic illustration. No on-image text.
- Pages tell the story in order; index 1 is the first interior page.
- Each page is one self-contained illustration suitable for full-bleed display.
- Every prompt must include: the art-style paragraph, the negative-style line,
  any recurring characters present (using their anchor tags), the scene action,
  the camera/composition cue, the lighting/mood, and "no on-image text".
- Keep each prompt under ~600 characters.
- It's fine to leave `seed` null; only fill it if you want to lock a look you
  re-use across pages.

## Output format

Return **exactly one JSON object** matching this shape (see
`schemas/storyboard.schema.json`):

```json
{
  "series_slug": "{{series_slug}}",
  "book_id": "{{book_id}}",
  "default_size": "{{default_size}}",
  "default_quality": "{{default_quality}}",
  "cover": {
    "prompt": "<full self-contained prompt for the cover, including art style + negative + characters + composition + lighting>",
    "size": "{{default_size}}",
    "quality": "high",
    "seed": null,
    "notes": "optional human note"
  },
  "pages": [
    {
      "index": 1,
      "prompt": "<full self-contained prompt for page 1>",
      "size": "{{default_size}}",
      "quality": "{{default_quality}}",
      "seed": null,
      "notes": "optional"
    }
    // ... up to page_count entries, indexes 1..{{page_count}}
  ]
}
```

Rules:

- Output **only** the JSON object.
- `pages` must have exactly **{{page_count}}** entries with indexes 1 through
  {{page_count}} in order.
- `series_slug` must be `{{series_slug}}` and `book_id` must be `{{book_id}}`.
