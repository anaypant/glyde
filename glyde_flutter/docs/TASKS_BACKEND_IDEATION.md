# ACS Tasks — Backend Implementation Ideation

## Overview

**Tasks** are ACS-recommended actions for the realtor when the system is **not certain enough** to auto-execute. They appear only in safe-mode or low-confidence scenarios, serving as suggestions rather than mandatory approvals.

| Concept | Priority Items | Tasks |
|--------|----------------|-------|
| **When** | ACS has a concrete action ready (e.g. email draft) | ACS is uncertain; recommends action |
| **User action** | Approve / Deny / Edit | Review / Act / Dismiss |
| **Examples** | Email draft to approve | "Consider following up with Sarah", "Review duplicate contact" |

---

## Task Types (General → Specific)

| General Type | Specific Types | Example |
|--------------|----------------|---------|
| **contact** | merge, update, review_duplicate, enrich | "John Smith may be duplicate of John D. Smith" |
| **email** | follow_up, draft_reply, send | "Sarah hasn't responded in 5 days" |
| **text** | send, follow_up | "Mike showed high intent, no contact in 2 weeks" |
| **follow_up** | schedule, complete | "Follow-up due for lead #123" |
| **lead** | qualify, score, assign | "New lead needs qualification" |
| **other** | — | Generic recommendations |

---

## When Tasks Are Generated (Safe Mode Integration)

Tasks should be created when:

1. **Safe mode level 1–2** — ACS stores actions in ACS-only; realtor sees them as tasks to review/approve.
2. **Low confidence** — ACS confidence score below threshold (e.g. contact enrichment "Low", lead scoring ambiguous).
3. **Ambiguous intent** — e.g. email could be auto-responded but context is unclear.
4. **Policy blocks auto-execution** — e.g. `lcp_safe_mode=true` → draft instead of send; that draft becomes a priority item, but *other* uncertain actions become tasks.

**Key rule:** If ACS *can* and *does* auto-execute (or create a draft for approval), it's a **priority item**, not a task. Tasks are for "ACS couldn't decide, so here's a suggestion."

---

## Backend Architecture Ideas

### 1. Task Generation Points

| Workflow | When to emit task |
|----------|-------------------|
| **Contact enrichment** | Low/Medium confidence → "Review enriched contact" |
| **LCP email** | Safe mode + uncertain tone → "Consider replying to X" (if not drafting) |
| **Lead scoring** | Ambiguous score → "Review lead for qualification" |
| **FUB chat tools** | Safe mode 1 → "Contact update stored in ACS; review to sync to FUB" |
| **Follow-up scheduler** | Couldn't pick best time → "Schedule follow-up for contact X" |

### 2. Data Model (Firestore)

```
Collection: Tasks (or UserTasks)
Document ID: {user_id}_{task_id}

Fields:
- id: string
- user_id: string
- type: "contact" | "email" | "text" | "follow_up" | "lead" | "other"
- title: string
- description: string
- action_label: string (e.g. "Review", "Draft reply")
- entity_id: string? (contact_id, thread_id, etc.)
- entity_type: string? ("contact", "email_thread", ...)
- reason: string? ("ACS confidence below threshold", "Safe mode")
- priority: 1-5 (optional)
- status: "pending" | "dismissed" | "completed"
- metadata: map (flexible)
- created_at: timestamp
- updated_at: timestamp
```

### 3. API Endpoints

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/tasks/recommended` | List pending tasks for user (X-User-ID) |
| POST | `/tasks/{task_id}/dismiss` | Mark task as dismissed |
| POST | `/tasks/{task_id}/complete` | Mark as completed (optional; if user acted) |

Response shape for `GET /tasks/recommended`:

```json
{
  "tasks": [
    {
      "id": "task-abc123",
      "type": "contact",
      "title": "Review possible duplicate contact",
      "description": "John Smith may be a duplicate of John D. Smith.",
      "action_label": "Review",
      "entity_id": "contact-123",
      "entity_type": "contact",
      "reason": "ACS confidence below threshold",
      "priority": 3,
      "created_at": "2025-03-18T12:00:00Z"
    }
  ]
}
```

### 4. Integration with Existing Workflows

- **Contact enrichment** (`contact_enrichment.py`): When confidence is Low/Medium, write a task to Firestore instead of (or in addition to) returning enriched data to the caller.
- **FUB chat tools** (`fub_chat_tools.py`): When `safe_mode=1` and a write is stored in ACS, emit a task: "Review contact X update to sync to FUB."
- **LCP email** (`lcp_email_auto_response.py`): When `lcp_safe_mode=true`, drafts are already priority items. For *other* emails ACS couldn't draft (e.g. unclear intent), emit a task: "Consider replying to [subject]."
- **Lead scoring** (`lead_scoring.py`): When score is ambiguous, emit task: "Review lead for qualification."

### 5. Task Lifecycle

1. **Create** — Workflow emits task to Firestore (or Tasks service).
2. **Fetch** — Flutter calls `GET /tasks/recommended`; backend returns `status=pending` tasks.
3. **Act** — User taps task → navigates to entity (contact, email, etc.). Optional: `POST /tasks/{id}/complete`.
4. **Dismiss** — User dismisses → `POST /tasks/{id}/dismiss` → `status=dismissed`.

### 6. Deduplication

- Same entity + same type + recent (e.g. 24h) → don't create duplicate task.
- Use `(user_id, entity_id, entity_type, type)` as composite key for dedup.

---

## Summary

| Layer | Responsibility |
|-------|----------------|
| **Workflows** | Emit tasks when uncertain + safe mode blocks auto-execution |
| **Tasks service** | Store, fetch, dismiss, dedupe |
| **API** | `GET /tasks/recommended`, `POST /tasks/{id}/dismiss` |
| **Flutter** | Display tasks, navigate on tap, call dismiss |

Tasks complement priority items: **priority items** = "ACS did something, you approve"; **tasks** = "ACS suggests you do something."
