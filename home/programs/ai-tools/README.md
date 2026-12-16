# Global agents and skills

Both folders are installed by `default.nix` on rebuild:

- `agents/*.md` → `~/.config/opencode/agents/` (OpenCode global agents)
- `skills/<id>/` → `~/.agents/skills/` (OpenCode global skills, pstack layout)

Conventions follow pstack:

```text
skills/<id>/
  SKILL.md             # frontmatter: name (== folder id), description
  references/          # optional docs the skill points at
  scripts/             # optional helpers
  agents/openai.yaml   # optional Codex mirror of disable-model-invocation
```

- Set `disable-model-invocation: true` in `SKILL.md` for skills that should not be
  auto-advertised; they are still loadable by name.
- Agents are Markdown with `description`, `mode` (`primary`/`subagent`), optional
  `model`, `permissions`; the body is the system prompt.
- Project-only agents/skills belong in `<repo>/.opencode/agents/` and
  `<repo>/.opencode/skills/` (committed with the repo, no rebuild).
- Skills installed by `npx skills` (pstack, obsidian, roblox-luau) are managed by
  the project's `skills-lock.json`, not here.
