# <CONTEXT> Context Pull Request Template

## 📌 Summary & Milestone
- Target milestone: `<milestone-name>`
- Describe the feature/fix being delivered and why it belongs to this milestone.
- List the primary changes (CBQ endpoints, UI updates, documentation, etc.).

## ✅ Checklist
- [ ] Linked issues/tasks: `<#issue>` (must correspond to the milestone scope).
- [ ] Code follows `AGENTS.md` and `.github/copilot-instructions.md` (English-only comments, doc placement under `doc/`).
- [ ] Added/updated OpenAPI annotations (`OpenApi\Attributes`) and regenerated `openapi.json` if endpoints changed.
- [ ] Documentation updated as needed (moved to `doc/` except root `README.md`).
- [ ] Tests added/updated OR manual validation recorded.
- [ ] `./vendor/bin/phpunit` (or relevant suite) executed.
- [ ] `./vendor/bin/pint` executed.

## 🧪 Testing Evidence
```
- ./vendor/bin/phpunit
- ./vendor/bin/pint
- Manual: <describe scenario/results>
```

## 🔁 Follow-up / Notes
- [ ] No leftover TODOs or commented debug code.
- [ ] Outstanding risks or future enhancements captured in issues.
