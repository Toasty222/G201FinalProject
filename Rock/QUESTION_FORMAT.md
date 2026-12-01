# Rock question format

OpenAI Codex wrote the quiz system, the templates, and this guide. Each rock in `rock_questions.json` has templates for composition, minerals, USGS critical minerals, and crystal chemistry.

1. Type your question or sentence in `prompt`. Put four underscores (`____`) wherever a player should click and type an answer.
2. Replace the empty string in `answers` with the correct answer. Add more strings to that array for other accepted answers to the same blank.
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

An empty `prompt` keeps a template out of the game until you fill it in. You can add questions by copying a template into the same rock's list.

For a chemical formula where letter case matters, add `"case_sensitive": true` to that blank:

```json
{
  "answers": ["YourFormulaHere"],
  "case_sensitive": true
}
```

Answer checking ignores repeated spaces and, by default, capitalization. It otherwise requires an exact match to an accepted answer. The player must answer every blank correctly before advancing. If a rock has no completed questions, the game says its questions have not been added yet.
