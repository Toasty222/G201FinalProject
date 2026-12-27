# Rock question format

OpenAI Codex adapted the quiz system and expanded the field notes, questions and guide. Each specimen has four questions in `rock_questions.json`. Give the player enough evidence in the scan to answer each one.

## Specimens

Edit `rock_list.csv` as comma-separated UTF-8 text. Keep the header and the three columns in order. Each row creates one specimen. Use a unique lowercase ID with underscores, a hex color and a description. Use actual line breaks inside quoted descriptions for paragraphs. Double any embedded quotation marks.

```csv
rock_id,color,description
basalt,#535460,"This mafic lava cooled quickly, forming tiny grains.
The fine-grained texture is called aphanitic."
```

The ID must match the key in `rock_questions.json`. Row order determines placement. Keep `rock_list.csv.import` alongside the table so Redot packages the CSV as raw data. Restart the project to load edits and export again to update a packaged build.

## Questions

1. Type your question or sentence in `prompt`. Put four underscores (`____`) wherever a player should click and type an answer.
2. Put the correct answer in `answers`. Add more strings to that array for other accepted answers to the same blank.
3. For a prompt with multiple blanks, add a separate entry in `blanks` for each marker, in the order they appear in the prompt.

```json
{
  "topic": "Composition",
  "prompt": "The composition is ____, and a mineral present is ____.",
  "blanks": [
    { "answers": ["first answer", "alternate first answer"] },
    { "answers": ["second answer"] }
  ]
}
```

An empty `prompt` keeps a template out of the game until you fill it in. You can add questions by copying an existing question into the same rock's list.

For a chemical formula where letter case matters, add `"case_sensitive": true` to that blank.

```json
{
  "answers": ["YourFormulaHere"],
  "case_sensitive": true
}
```

Answer checking ignores repeated spaces and, by default, capitalization. It otherwise requires an exact match to an accepted answer. The player must answer every blank correctly before advancing. If a rock has no completed questions, the game says its questions have not been added yet.
