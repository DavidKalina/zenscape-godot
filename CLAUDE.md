@AGENTS.md

# Claude Code workflow

- Load `iterate` before any build, fix or experiment and follow its lanes,
  budgets and context rules. A small ask is one lane.
- Delegated work goes one round per agent. A round ends with its commits and
  a short handoff doc, and the next round is a fresh agent briefed from that
  doc. A build that spans several stages, or would run long in one agent,
  runs as a loop of fresh agents.
