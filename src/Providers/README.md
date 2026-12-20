# Translation provider adapter contract

The current HTTP adapter supports these provider shapes:

| Provider ID | Endpoint behavior | Authentication | Success response |
|---|---|---|---|
| `openai` | OpenAI Chat Completions endpoint unless an HTTPS endpoint override is saved | Bearer token in Authorization header | `choices[0].message.content` |
| `gemini` | Gemini `generateContent` endpoint using the configured model unless an HTTPS endpoint override is saved | `x-goog-api-key` header | `candidates[0].content.parts[].text` |
| `deepl` | DeepL API Free endpoint unless an HTTPS endpoint override is saved | DeepL-Auth-Key Authorization header | `translations[0].text` |
| `custom` | User-supplied HTTPS endpoint | Bearer token in Authorization header | `translated_text`, `translation`, `data.translated_text` or `data.translation` |

## Custom JSON contract

Request:
```json
{
  "model": "model-id",
  "text": "source text",
  "source_language": null,
  "target_language": "vi",
  "mode": "quick"
}
```

Response:
```json
{
  "translated_text": "translated text"
}
```

For Hybrid refinement, the custom adapter also sends an optional `quick_translation` field containing the Quick draft. The endpoint should use the original `text` as the source of truth and the draft as contextual guidance.

The adapter does not support model discovery, provider usage/billing APIs, arbitrary custom authentication schemes or endpoint query parameters. Model identifiers and language support must be checked with the provider. Custom endpoints must use HTTPS and must not embed credentials in the URL. DeepL currently supports ordinary translation in this adapter but does not support the contextual refinement step; Hybrid keeps the Quick result and reports that refinement is unavailable.

Offline translation is not implemented; the UI must not describe OCR or cached responses as an offline model.
