# Implementation Log

This directory records what actually happened during each phase of the cubieBSD bringup. While the [roadmap](../roadmap/) describes what we plan to do, this log captures what was actually done, what worked, what failed, and lessons learned.

## Convention

After completing each roadmap phase, create a file named `phaseN-results.md` using the template below.

## Template

```markdown
# Phase N Results: [Title]

## Date
YYYY-MM-DD

## What Was Done
Actual steps taken (commands, configurations, etc.)

## What Worked
Successful outcomes, confirmed behavior.

## What Didn't Work
Failures encountered and how they were resolved.

## Deviations from Roadmap
Any changes from the original plan, and why.

## Lessons Learned
Insights gained that may be useful for future work or for others following this project.

## Artifacts Produced
List any images, config files, binaries, or other outputs created during this phase.

## Time Spent
Approximate hours/days spent on this phase.
```

## Log Entries

- [Phase 1: Boot Chain](phase1-results.md) — 2026-02-13 — FreeBSD boots on Cubieboard via U-Boot EFI, SSH confirmed working, HDMI root cause identified
- [Phase 2: HDMI Display](phase2-results.md) — 2026-02-14 — U-Boot video fix (edid=0), HDMI pipeline analysis, full from-source build pipeline (buildworld + buildkernel + makefs/mkimg SD card image)
