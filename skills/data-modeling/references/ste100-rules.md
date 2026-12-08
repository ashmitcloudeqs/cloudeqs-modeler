# Writing rules (ASD-STE100 style)

ASD-STE100 is Simplified Technical English. These are the working rules for the
specification. No certified checker is available. Do not say a document "passes" ASD-STE100.
Say "written to ASD-STE100 rules, not checked with a certified tool".

## 1. Rules

| No. | Rule | Example |
|---|---|---|
| 1 | Use short sentences. Procedure: 20 words or less. Description: 25 words or less. | "Load the table. Declare it in `sources.yml`." |
| 2 | One instruction in each sentence. | Write two sentences, not "load and declare". |
| 3 | Use the active voice. | "The model removes deleted rows." |
| 4 | Use the present tense. | "The view returns one row for each month." |
| 5 | Use "must" for a requirement. Use "should" for advice. Use "can" for an option. | "You must test the key." |
| 6 | Use one word for one thing. Do not change a term in the document. | Always "opportunity", never also "deal". |
| 7 | Do not use contractions. | "does not", not the short form |
| 8 | Write each abbreviation in full at its first use. | "third normal form (3NF)" |
| 9 | Use simple verbs. | "use", not "utilize"; "start", not "commence" |
| 10 | Do not use idioms or phrasal humor. | |
| 11 | Put the condition before the instruction. | "If the key is null, reject the row." |
| 12 | Use a list or a table for three or more items. | |
| 13 | Use numerals for numbers. Write the unit. | "3 days", "36 months" |
| 14 | Do not use a noun cluster of more than 3 nouns. | "model test list", not "silver model quality test result list" |
| 15 | Keep a paragraph to 6 sentences or less. | |

## 2. Terms

Define these terms once in the document header or use them as written.

| Use | Do not use |
|---|---|
| grain | level of detail, granularity |
| key | identifier (when you mean a key) |
| must | shall, has to |
| load | ingest, pull |
| build | materialize (in prose) |
| table, view, model | object, artifact |
| null | blank, empty (for the value null) |
| deleted flag | tombstone |

Use `code font` for a table name, a column name, a variable, a command, or a file name.

## 3. Quick check before you finish

1. Search for contractions (`'s`, `n't`, `'re`). Remove them.
2. Search for "should be able", "can be", "is being". Rewrite in the active voice.
3. Search for sentences with more than 25 words. Split them.
4. Check that each term is used for one meaning.
5. Check each abbreviation at its first use.
