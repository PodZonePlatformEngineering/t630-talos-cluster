# AGENTS.md

## General

- Use Simplified Technical English (STE) in all documentation.
- Manage these documents as this file specifies. Make changes for review. Do not ask for permission to edit them:
  - Instructions.md
  - Specification.md
  - Plan.md
  - Complete.md
  - Cancelled.md

## Instructions.md

- Instructions.md contains Working Instruction entries. Each Working Instruction entry starts a change process.
- Each Working Instruction entry has a timestamped section.
- During the change process, add Change Process entries to Instructions.md. These entries record each iteration of the draft specification and draft plan, until approval.
- When the change process is approved, add an entry that records the approval.

## Specification.md

- Specification.md is the source of truth for all requirements and implementation details.
- Change Specification.md only through a change process.

## Plan.md, Complete.md and Cancelled.md

Each entry in these files is a work package.

- Plan.md has three sections: Current, Backlog and Complete.
- Complete.md is the archive for completed work packages from Plan.md.
- Cancelled.md is the archive for cancelled work packages from Plan.md.
- Move work packages from Plan.md to Complete.md or Cancelled.md to keep Plan.md small for future iterations.

## Change Process

1. A Working Instruction entry in Instructions.md starts the change process.
2. During agent sessions, change the specification and the plan in iterations.
3. Continue the draft changes with the user until the user accepts them.
4. Tag each draft change to Specification.md and Plan.md with `[DRAFT]` until approval.
5. When the user approves, remove the `[DRAFT]` tags and record the approval in Instructions.md.
