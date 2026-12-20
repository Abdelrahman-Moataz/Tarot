# tarot-reading

Joins the three cards of a spread into one reading in Egyptian Arabic, tied to
the question the person typed. Deployed on Abdelrahman's own Supabase project
(ref `jvqjgymftnohgbbcxkoo`, the one SeedRoad runs on), next to `idea-coach`.
It reads the same function secrets - `GEMINI_API_KEY`, `GROQ_API_KEY`,
`OPENROUTER_API_KEY` - and adds none of its own.

Request:

```json
{ "question": "…", "cards": [{ "position": "الماضي", "name": "…", "reversed": false, "text": "…" }] }
```

Answer, either

```json
{ "ok": true, "reading": "…", "provider": "gemini" }
```

or, when every provider fails,

```json
{ "ok": false, "reason": "unavailable" }
```

The app treats `ok:false` as "no joined reading": it shows the three written
card readings it already carries and says the joined one is not available.
Nothing is invented on either side.

The app calls it through `--dart-define=READER_URL=https://<ref>.supabase.co/functions/v1/tarot-reading`
and sends the project's publishable key as the bearer token. No key is ever
compiled into the app beyond the publishable one.
