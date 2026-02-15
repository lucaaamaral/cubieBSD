# Architecture Decision Records (ADRs)

This directory documents key technical decisions made during the cubieBSD project. Each decision records the context, options considered, the choice made, and the reasoning behind it.

## Format

Each ADR follows this structure:

```
# ADR-NNN: Title
## Status
Accepted | Superseded | Deprecated
## Context
What prompted this decision.
## Options Considered
### Option A: ...
- Pros: ...
- Cons: ...
### Option B: ...
- Pros: ...
- Cons: ...
## Decision
Which option was chosen and why.
## Consequences
What this decision means going forward.
```

## Index

| ADR | Title | Status |
|---|---|---|
| [001](001-freebsd-version.md) | FreeBSD Version | Accepted |
| [002](002-bootloader.md) | Bootloader | Accepted |
| [003](003-boot-method.md) | Boot Method | Accepted (revised) |
| [004](004-build-environment.md) | Build Environment | Accepted (revised) |
| [005](005-kernel-config.md) | Kernel Configuration | Accepted |
| [006](006-rootfs-device.md) | Root Filesystem Device | Accepted |
| [007](007-nand-strategy.md) | NAND Strategy | Accepted |
| [008](008-persistence-strategy.md) | Persistence Strategy | Accepted |

## When to Update

- If a decision changes during implementation, update the ADR status to "Superseded" and create a new ADR with the revised decision.
- Add new ADRs as new decisions arise during implementation.
