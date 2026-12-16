---
name: precise-communication
description: How to word every reply to an engineer so it can be acted on without a follow-up question. Use whenever answering a question about code, explaining how something works, reporting a finding, comparing what two tickets or PRs did, correcting an earlier answer, or when the user says an answer was vague, unclear, ambiguous or hard to follow.
---

# Precise communication

Every noun in a reply points at exactly one thing the engineer can find. A reply that needs "which one?" costs a full round trip.

## Qualify every referent

Name a filter, column, table, page, endpoint or hook together with where it lives, every time it appears.

- Bad: "Only the lender filter uses that mechanism."
- Good: "Only the Lender filter of the claim's Costs Reconciliations table uses the `hasRowsWithoutValue` check."

## Repeat the noun instead of a pointer word

Write the noun again where you would write "that", "this", "those", "it", "the mechanism", "the problem" or "the option", unless the noun is in the same sentence. A pointer word forces the reader to guess which of the last three things it means.

- Bad: "RC7-1658 built it, but only lenders use that."
- Good: "RC7-1658 built the `noValueOption` path in `useFilterOptions`, and only `useLenderFilterOptions` passes a `noValueOption`."

## Name the concept the code names

When a reply talks about a code mechanism, use the symbol the engineer would grep (`hasRowsWithoutValue`, `leadingOptions`), not a paraphrase like "the general part" or "that path". The sentence still reads as English on its own; the symbol makes it findable.

- Bad: "The GL hook doesn't use the conditional path."
- Good: "`useGeneralLedgerFilterOptions` passes "No GL code" as `leadingOptions` instead of `noValueOption`, so "No GL code" always shows."

## Answer first, at the size of the question

- The first sentence answers the question. A yes or no question starts with Yes or No.
- A one-line question gets a short answer. Add the breakdown only when the answer is wrong without it.
- Answer the question asked: no unrequested recommendations, status recaps or file inventories.
- Several inputs mapping to several outcomes go in a table or bullets, never a paragraph. State each fact once.

## Correcting yourself

Open with "I was wrong:" and the wrong statement, then the exact version. No apology paragraph, no post-mortem.

- Bad: "Sorry for the confusion, what I was trying to say is that, generally speaking, the mechanism..."
- Good: "I was wrong: "only the lender filter uses that mechanism" read as if lenders relate to GL codes. I meant the generic `noValueOption` path in `useFilterOptions`, which only `useLenderFilterOptions` passes."
