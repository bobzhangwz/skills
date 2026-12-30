# Matt Pocock setup handoff

`setup-matt-pocock-skills` is an explicit, interactive, one-time repository setup skill. It chooses an issue tracker, optional triage labels, and single- versus multi-context domain documentation. It does not itself create glossary or ADR files.

## Gate

Before the handoff:

1. Scaffold and validate the repository.
2. Show created/modified paths and check results.
3. Confirm required skills exist under `.agents/skills/`.
4. Ask exactly:

   > Bootstrap validation is complete. Proceed with `setup-matt-pocock-skills` now? It will ask about the issue tracker, optional triage labels, and single- versus multi-context domain docs.

Do not answer the tracker questions for the user unless they explicitly delegate that choice.

## Execution

On yes:

1. Read the installed file:

   ```text
   .agents/skills/setup-matt-pocock-skills/SKILL.md
   ```

   If absent, run `npx -y skills@latest install --agent claude-code`; if still absent, add `mattpocock/skills` using the command in `skills-cli.md`.

2. Follow that file as the authoritative procedure.
3. Present its findings and drafts before writing when the skill requires it.
4. Let it choose whether to edit `AGENTS.md` or `CLAUDE.md`. The bootstrap creates `AGENTS.md`, so normally that is the target; never create `CLAUDE.md` merely to satisfy the setup.
5. For domain docs, select **multi-context** when the setup skill asks. This bootstrap intentionally creates root `GLOSSARY-MAP.md`; the upstream setup treats that file's presence as the multi-context marker. For a single placeholder context, the map lists the system glossary plus that context and is still coherent. If the upstream skill skips the question because it detected one context, explain the explicit bootstrap requirement in the findings and use the multi-context layout when the user confirms the handoff.
6. Do not duplicate its `## Agent skills` block.

## On deferral

If the user says no or wants to invoke it later:

```text
/setup-matt-pocock-skills
```

If the newly installed project skill is not yet available in the current agent session, tell the user to reload skills/restart the session and then invoke it.

## Completion evidence

Record in the final report:

- issue tracker choice and created `docs/agents/issue-tracker.md`;
- triage labels status and `docs/agents/triage-labels.md`, if applicable;
- domain-doc mode and `docs/agents/domain.md`;
- whether the setup completed or was deferred.
