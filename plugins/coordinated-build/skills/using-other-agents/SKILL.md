---
name: using-other-agents
description: Use when a task needs information or data that only another agent can reach (Microsoft 365 Copilot / Work IQ for the organisation's own policies and documents, Databricks Genie for data Claude may not read). Claude writes the prompt, the user runs it there and brings the answer back.
---

# Using other agents

Some things Claude can't do or can't see. Another agent can reach them. Claude writes the
prompt, the user runs it in that agent, and the user brings the answer back.

## When to use

- Only for what Claude can't do itself or can't see.
- It is not the default route. Try Claude's own tools first.
- Only within the organisation's rules. Taking an answer out of one agent and into another
  moves information, so check what the organisation's information governance allows first, and
  keep to any conditions it sets.

## The pattern

1. Name the question, and why another agent is needed.
2. Write a self-contained prompt. Start it with an **OUTPUT RULE**: what must be left out of
   the answer.
3. Give it to the user in a copyable code block. A prompt that will be reused goes in an issue
   or a file as well, not only in chat. Chat loses things.
4. Ask for a Markdown (.md) document as the output, so it is clean to save and paste.
5. When the answer comes back, **check it before using it**. If anything disallowed is in it,
   repost a cleaned version and delete the original. Don't edit the original.
6. Record what came back where the work lives, for example an issue comment.

## Microsoft 365 Copilot / Work IQ

Use it for questions about the organisation's own policies, procedures and documents. They
live in SharePoint, Teams and email. It is the default agent for these.

- **Output rule.** Leave out personal names, email addresses, links and URLs, mailbox, tenant
  or document IDs, internal document titles and reference numbers, details of customers,
  service users or staff, and confidential or commercial material. Name people by team or role.
- **Frame it** as documenting what policy says, not as asking for advice.
- **Paste as plain text.** Use the code block's copy button. Pasting with HTML formatting can
  make Copilot refuse.
- **Published external standards stay the primary source** for designs. The organisation's
  policy is one reference, measured against them.

## Databricks Genie

Use it only for specific cases where Claude may not read the data but Genie can, for example
free-text columns or other restricted tables. Genie usage is metered, so keep it to what
Claude can't do.

- **Output rule.** Aggregates only, with small numbers suppressed to the organisation's
  disclosure threshold. As a default: every count is 10 or more, smaller counts show as "<10",
  and no two published counts differ by less than 10. No free text, quotes or paraphrases, no
  keys, ids, names, dates or location names. Return Markdown tables plus the SQL that was run.
- **Don't create Genie spaces.** Use the workspace as it is.
- **Clone first.** Clone the repos Genie needs into the user's workspace as Git folders, in a
  folder of their own (for example `/Users/<user>/claude-repos/`). Have the user Pull before
  running.
- **Files, not tables.** Genie can write files to a Unity Catalog Volume, not tables. Design
  the task to persist to Volume files:
  - write with SQL `INSERT OVERWRITE DIRECTORY ... USING CSV`;
  - read back with `read_files`;
  - read ID columns as STRING.
- **Model labels aren't human truth.** Have the user hand-label a sample, and measure
  agreement with the model labels (kappa).
